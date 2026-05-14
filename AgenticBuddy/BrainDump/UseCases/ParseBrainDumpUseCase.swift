import Foundation

struct ParseBrainDumpUseCase {
    let service: FoundationModelService = .shared
    
    func execute(input: String) async throws -> [AppTask] {
        let response = try await service.parseBrainDump(input: input)
        return response.tasks
    }
}
