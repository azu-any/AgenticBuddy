import Foundation

struct MockData {
    static let sampleTasks = [
        AppTask(title: "Finish the dashboard integration", dueDate: Date().addingTimeInterval(86400 * 2), priority: .high, isCompleted: false),
        AppTask(title: "Buy coffee", dueDate: nil, priority: .low, isCompleted: false),
        AppTask(title: "Prepare for technical interview", dueDate: Date().addingTimeInterval(86400 * 5), priority: .high, isCompleted: false, subTasks: [
            AppTask(title: "Review algorithms", priority: .high),
            AppTask(title: "Do mock interview", priority: .medium)
        ])
    ]
}
