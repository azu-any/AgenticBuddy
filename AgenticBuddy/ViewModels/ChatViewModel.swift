//
//  ChatViewModel.swift
//  AgenticBuddy
//
//  Created by Azuany Mila Cerón on 5/13/26.
//


import Foundation
import MLXLMCommon
import UniformTypeIdentifiers

/// ViewModel that manages the chat interface and coordinates with MLXService for text generation.
/// Handles user input, message history, media attachments, and generation state.
@Observable
@MainActor
class ChatViewModel {
    /// Service responsible for ML model operations
    private let mlxService: MLXService
    var brainDumpVM: BrainDumpViewModel?

    init(mlxService: MLXService, brainDumpVM: BrainDumpViewModel? = nil) {
        self.mlxService = mlxService
        self.brainDumpVM = brainDumpVM
    }

    /// Current user input text
    var prompt: String = ""

    /// Map of integer IDs to UUIDs for robust agentic tool calling
    private var taskMapping: [Int: UUID] = [:]

    /// Chat history containing system, user, and assistant messages
    var messages: [Message] = [
        .system("You are a helpful assistant!")
    ]

    /// Currently selected language model for generation
    var selectedModel: LMModel = MLXService.availableModels.first!

    /// Manages image and video attachments for the current message
    var mediaSelection = MediaSelection()

    /// Indicates if text generation is in progress
    var isGenerating = false

    /// Current generation task, used for cancellation
    private var generateTask: Task<Void, any Error>?

    /// Stores performance metrics from the current generation
    private var generateCompletionInfo: GenerateCompletionInfo?

    /// Current generation speed in tokens per second
    var tokensPerSecond: Double {
        generateCompletionInfo?.tokensPerSecond ?? 0
    }

    /// Progress of the current model download, if any
    var modelDownloadProgress: Progress? {
        mlxService.modelDownloadProgress
    }

    /// Most recent error message, if any
    var errorMessage: String?

    /// Generates response for the current prompt and media attachments
    func generate() async {
        // Cancel any existing generation task
        if let existingTask = generateTask {
            existingTask.cancel()
            generateTask = nil
        }

        // Construct dynamic system prompt with tasks
        var systemPrompt = "You are a helpful productivity assistant."
        taskMapping.removeAll()
        
        if let vm = brainDumpVM {
            systemPrompt += "\nHere are the user's current tasks:\n"
            var currentId = 1
            for task in vm.parsedTasks {
                taskMapping[currentId] = task.id
                systemPrompt += "\(currentId). [\(task.isCompleted ? "x" : " ")] \(task.title)\n"
                currentId += 1
                
                if let subTasks = task.subTasks {
                    for sub in subTasks {
                        taskMapping[currentId] = sub.id
                        systemPrompt += "  \(currentId). [\(sub.isCompleted ? "x" : " ")] \(sub.title)\n"
                        currentId += 1
                    }
                }
            }
            systemPrompt += "\nIf the user asks you to complete a task, you MUST output the following exact text anywhere in your response:\n[COMPLETE_TASK: task-integer-id]\nFor example: [COMPLETE_TASK: 1]\nDo NOT use quotes, code blocks, or any other formatting."
        }
        
        if !messages.isEmpty {
            messages[0] = .system(systemPrompt)
        }

        isGenerating = true

        // Add user message with any media attachments
        messages.append(.user(prompt, images: mediaSelection.images, videos: mediaSelection.videos))
        // Add empty assistant message that will be filled during generation
        messages.append(.assistant(""))

        // Clear the input after sending
        clear(.prompt)

        generateTask = Task {
            // Process generation chunks and update UI
            for await generation in try await mlxService.generate(
                messages: messages, model: selectedModel)
            {
                switch generation {
                case .chunk(let chunk):
                    // Append new text to the current assistant message
                    if let assistantMessage = messages.last {
                        assistantMessage.content += chunk
                        
                        // Intercept tool call
                        if assistantMessage.content.contains("[COMPLETE_TASK:") {
                            if let regex = try? NSRegularExpression(pattern: "\\[COMPLETE_TASK:\\s*[\"'<]?(\\d+)[\"'>]?\\]", options: .caseInsensitive) {
                                let nsString = assistantMessage.content as NSString
                                let results = regex.matches(in: assistantMessage.content, range: NSRange(location: 0, length: nsString.length))
                                
                                for result in results {
                                    let idString = nsString.substring(with: result.range(at: 1))
                                    if let integerId = Int(idString), let uuid = self.taskMapping[integerId] {
                                        Task { @MainActor in
                                            self.brainDumpVM?.toggleCompletion(for: uuid)
                                        }
                                    }
                                }
                                // Scrub the command from the UI
                                assistantMessage.content = regex.stringByReplacingMatches(in: assistantMessage.content, range: NSRange(location: 0, length: nsString.length), withTemplate: "")
                            }
                        }
                    }
                case .info(let info):
                    // Update performance metrics
                    generateCompletionInfo = info
                case .toolCall(let call):
                    break
                }
            }
        }

        do {
            // Handle task completion and cancellation
            try await withTaskCancellationHandler {
                try await generateTask?.value
            } onCancel: {
                Task { @MainActor in
                    generateTask?.cancel()

                    // Mark message as cancelled
                    if let assistantMessage = messages.last {
                        assistantMessage.content += "\n[Cancelled]"
                    }
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isGenerating = false
        generateTask = nil
    }

    /// Processes and adds media attachments to the current message
    func addMedia(_ result: Result<URL, any Error>) {
        do {
            let url = try result.get()

            // Determine media type and add to appropriate collection
            if let mediaType = UTType(filenameExtension: url.pathExtension) {
                if mediaType.conforms(to: .image) {
                    mediaSelection.images = [url]
                } else if mediaType.conforms(to: .movie) {
                    mediaSelection.videos = [url]
                }
            }
        } catch {
            errorMessage = "Failed to load media item.\n\nError: \(error)"
        }
    }

    /// Clears various aspects of the chat state based on provided options
    func clear(_ options: ClearOption) {
        if options.contains(.prompt) {
            prompt = ""
            mediaSelection = .init()
        }

        if options.contains(.chat) {
            messages = []
            generateTask?.cancel()
        }

        if options.contains(.meta) {
            generateCompletionInfo = nil
        }

        errorMessage = nil
    }
}

/// Manages the state of media attachments in the chat
@Observable
class MediaSelection {
    /// Controls visibility of media selection UI
    var isShowing = false

    /// Currently selected image URLs
    var images: [URL] = [] {
        didSet {
            didSetURLs(oldValue, images)
        }
    }

    /// Currently selected video URLs
    var videos: [URL] = [] {
        didSet {
            didSetURLs(oldValue, videos)
        }
    }

    /// Whether any media is currently selected
    var isEmpty: Bool {
        images.isEmpty && videos.isEmpty
    }

    private func didSetURLs(_ old: [URL], _ new: [URL]) {
        // the urls we get from fileImporter require SSB calls to access
        new.filter { !old.contains($0) }.forEach { _ = $0.startAccessingSecurityScopedResource() }
        old.filter { !new.contains($0) }.forEach { $0.stopAccessingSecurityScopedResource() }
    }
}

/// Options for clearing different aspects of the chat state
struct ClearOption: RawRepresentable, OptionSet {
    let rawValue: Int

    /// Clears current prompt and media selection
    static let prompt = ClearOption(rawValue: 1 << 0)
    /// Clears chat history and cancels generation
    static let chat = ClearOption(rawValue: 1 << 1)
    /// Clears generation metadata
    static let meta = ClearOption(rawValue: 1 << 2)
}
