import Foundation

struct DecomposeTaskUseCase {
    let service: FoundationModelService = .shared
    
    func execute(taskTitle: String) async throws -> [AppTask] {
        return try await service.decomposeTask(taskTitle: taskTitle)
    }
}
