import Foundation
import MLXLMCommon

class FoundationModelService {
    static let shared = FoundationModelService()
    
    // Hold an instance of MLXService to utilize its model cache across calls
    private let mlxService = MLXService()
    
    private init() {}
    
    /// Parses a raw user input string into a structured TaskResponse using Guided Generation.
    func parseBrainDump(input: String) async throws -> TaskResponse {
        let prompt = PromptTemplates.brainDumpParserPrompt(userInput: input, currentDate: Date())
        
        // Construct the message array
        let message = Message.user(prompt)
        
        // Use the same default model as the chat UI for consistent speed
        let model = MLXService.availableModels.first!
        
        // Call the user's MLXService to generate text
        let stream = try await mlxService.generate(messages: [message], model: model)
        
        // Collect the generated tokens into a single string
        var jsonString = ""
        for await generation in stream {
            if let chunk = generation.chunk {
                jsonString += chunk
                // Print to console so the user knows it's generating and not frozen
                print(chunk, terminator: "")
                fflush(stdout)
            }
        }
        print("\n--- Generation Complete ---")
        
        // Clean up any potential markdown formatting from the LLM output
        var cleanJsonString = jsonString
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            
        // Strip out single-line comments that the LLM might hallucinate (e.g. // Friday or # Friday)
        cleanJsonString = cleanJsonString.replacingOccurrences(of: "(?m)(//|#).*$", with: "", options: .regularExpression)
            
        // Extract only the JSON block to discard any conversational text before or after
        if let firstBrace = cleanJsonString.firstIndex(of: "{"),
           let lastBrace = cleanJsonString.lastIndex(of: "}") {
            cleanJsonString = String(cleanJsonString[firstBrace...lastBrace])
        }
            
        // Ensure we can convert the generated string to Data
        guard let data = cleanJsonString.data(using: .utf8) else {
            throw URLError(.cannotDecodeRawData)
        }
        
        // Decode the generated JSON into our Swift Structs
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        do {
            let response = try decoder.decode(TaskResponse.self, from: data)
            return response
        } catch {
            print("Failed to decode AI response. Raw output was: \(jsonString)")
            throw error
        }
    }
    
    /// Decomposes a large task into smaller, actionable subtasks.
    func decomposeTask(taskTitle: String) async throws -> [AppTask] {
        let prompt = PromptTemplates.decomposeTaskPrompt(taskTitle: taskTitle)
        let message = Message.user(prompt)
        let model = MLXService.availableModels.first!
        
        let stream = try await mlxService.generate(messages: [message], model: model)
        
        var jsonString = ""
        for await generation in stream {
            if let chunk = generation.chunk {
                jsonString += chunk
                print(chunk, terminator: "")
                fflush(stdout)
            }
        }
        print("\n--- Decomposition Complete ---")
        
        var cleanJsonString = jsonString
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            
        cleanJsonString = cleanJsonString.replacingOccurrences(of: "(?m)(//|#).*$", with: "", options: .regularExpression)
            
        // Extract only the JSON block to discard any conversational text before or after
        if let firstBrace = cleanJsonString.firstIndex(of: "{"),
           let lastBrace = cleanJsonString.lastIndex(of: "}") {
            cleanJsonString = String(cleanJsonString[firstBrace...lastBrace])
        }
            
        guard let data = cleanJsonString.data(using: .utf8) else {
            throw URLError(.cannotDecodeRawData)
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        do {
            let response = try decoder.decode(TaskResponse.self, from: data)
            return response.tasks
        } catch {
            print("Failed to decode decomposition response. Raw output was: \(jsonString)")
            throw error
        }
    }
}
