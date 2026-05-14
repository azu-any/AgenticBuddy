import Foundation
import SwiftUI

@Observable
@MainActor
class BrainDumpViewModel {
    var inputText: String = ""
    var isProcessing: Bool = false
    var parsedTasks: [AppTask] = []
    var errorMessage: String?
    var decomposingTasks: Set<UUID> = []
    
    private let parseUseCase = ParseBrainDumpUseCase()
    private let decomposeUseCase = DecomposeTaskUseCase()
    
    func processBrainDump() async {
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        isProcessing = true
        errorMessage = nil
        
        do {
            let tasks = try await parseUseCase.execute(input: inputText)
            self.parsedTasks.append(contentsOf: tasks)
            self.inputText = ""
        } catch {
            self.errorMessage = "Failed to parse input: \\(error.localizedDescription)"
        }
        
        isProcessing = false
    }
    
    func decompose(task: AppTask) async {
        guard !decomposingTasks.contains(task.id) else { return }
        
        decomposingTasks.insert(task.id)
        errorMessage = nil
        
        do {
            let subTasks = try await decomposeUseCase.execute(taskTitle: task.title)
            
            // Find the task and inject the subtasks
            if let index = parsedTasks.firstIndex(where: { $0.id == task.id }) {
                parsedTasks[index].subTasks = subTasks
            }
        } catch {
            self.errorMessage = "Failed to decompose task: \\(error.localizedDescription)"
        }
        
        decomposingTasks.remove(task.id)
    }
    
    func toggleCompletion(for taskId: UUID) {
        // Check main tasks
        if let index = parsedTasks.firstIndex(where: { $0.id == taskId }) {
            parsedTasks[index].isCompleted = true
            return
        }
        
        // Check subtasks
        for i in 0..<parsedTasks.count {
            if let subTasks = parsedTasks[i].subTasks,
               let subIndex = subTasks.firstIndex(where: { $0.id == taskId }) {
                parsedTasks[i].subTasks![subIndex].isCompleted = true
                return
            }
        }
    }
}
