import SwiftUI

struct BrainDumpInputView: View {
    @State private var viewModel = BrainDumpViewModel()
    @State private var showingAssistant = false
    
    var body: some View {
        NavigationStack {
            VStack {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(viewModel.parsedTasks) { task in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Button {
                                        viewModel.toggleCompletion(for: task.id)
                                    } label: {
                                        Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(task.isCompleted ? .green : .gray)
                                    }
                                    .buttonStyle(.plain)
                                    
                                    VStack(alignment: .leading) {
                                        Text(task.title)
                                            .font(.headline)
                                        
                                        if let dueDate = task.dueDate {
                                            Text("Due: \(dueDate, style: .date)")
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    
                                    Spacer()
                                    
                                    priorityBadge(for: task.priority)
                                    
                                    // Sparkle Button / Loading Spinner
                                    if viewModel.decomposingTasks.contains(task.id) {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle())
                                            .padding(.leading, 4)
                                    } else if task.subTasks == nil {
                                        Button {
                                            Task {
                                                await viewModel.decompose(task: task)
                                            }
                                        } label: {
                                            Image(systemName: "sparkles")
                                                .foregroundColor(.yellow)
                                        }
                                        .buttonStyle(.plain)
                                        .padding(.leading, 4)
                                    }
                                }
                                
                                // Render subtasks if they exist
                                if let subTasks = task.subTasks, !subTasks.isEmpty {
                                    DisclosureGroup("Sub-tasks (\\(subTasks.count))") {
                                        VStack(alignment: .leading, spacing: 8) {
                                            ForEach(subTasks) { subTask in
                                                HStack {
                                                    Button {
                                                        viewModel.toggleCompletion(for: subTask.id)
                                                    } label: {
                                                        Image(systemName: subTask.isCompleted ? "checkmark.circle.fill" : "circle")
                                                            .foregroundColor(subTask.isCompleted ? .green : .gray)
                                                            .font(.caption)
                                                    }
                                                    .buttonStyle(.plain)
                                                    Text(subTask.title)
                                                        .font(.subheadline)
                                                    Spacer()
                                                    priorityBadge(for: subTask.priority)
                                                }
                                                .padding(.leading, 8)
                                                .padding(.top, 4)
                                            }
                                        }
                                    }
                                    .font(.subheadline)
                                    .tint(.blue)
                                    .padding(.top, 4)
                                }
                            }
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(12)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\\(task.title), Priority: \\(task.priority.rawValue)")
                            .accessibilityHint("Double tap to toggle completion status.")
                        }
                    }
                    .padding()
                }
                
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .padding(.horizontal)
                }
                
                HStack {
                    PromptField(
                        prompt: $viewModel.inputText,
                        sendButtonAction: {
                            Task {
                                await viewModel.processBrainDump()
                            }
                        },
                        mediaButtonAction: nil
                    )
                    .padding()
                }
                .padding()
                
                // Show AI generation/parsing progress state if active
                if viewModel.isProcessing {
                    ProgressView("Parsing tasks from Brain Dump...")
                        .padding()
                }
            }
            .navigationTitle("Brain Dump")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAssistant = true
                    } label: {
                        Image(systemName: "sparkles")
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingAssistant) {
                ChatView(brainDumpVM: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
    
    @ViewBuilder
    private func priorityBadge(for priority: AppTask.Priority) -> some View {
        Text(priority.rawValue.capitalized)
            .font(.caption2)
            .fontWeight(.bold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(badgeColor(for: priority).opacity(0.2))
            .foregroundColor(badgeColor(for: priority))
            .clipShape(Capsule())
    }
    
    private func badgeColor(for priority: AppTask.Priority) -> Color {
        switch priority {
        case .low: return .green
        case .medium: return .orange
        case .high: return .red
        }
    }
}

#Preview {
    BrainDumpInputView()
}
