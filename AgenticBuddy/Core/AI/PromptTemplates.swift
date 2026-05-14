import Foundation

enum PromptTemplates {
    static func brainDumpParserPrompt(userInput: String, currentDate: Date) -> String {
        let formatter = ISO8601DateFormatter()
        let dateString = formatter.string(from: currentDate)
        
        return """
        You are an intelligent task parsing assistant running on-device.
        The user will provide a raw, unstructured text describing things they need to do.
        Your job is to extract actionable tasks from this text and return them STRICTLY as a JSON object.
        
        Today's date and time is: \(dateString). Use this to calculate any relative due dates (e.g., "Friday", "tomorrow").

        Follow this exact JSON schema:
        {
          "tasks": [
            {
              "id": "UUID",
              "title": "String",
              "dueDate": "ISO8601 String",
              "priority": "low | medium | high (default to low)",
              "isCompleted": false
            }
          ]
        }

        User Input:
        "\(userInput)"

        Return ONLY valid JSON. Do NOT include markdown blocks, explanations, conversational text, or any inline comments (no // or # comments allowed).
        """
    }
    
    static func decomposeTaskPrompt(taskTitle: String) -> String {
        return """
        You are an intelligent productivity coach running on-device.
        The user has a task that is too broad or high-friction. Your job is to break it down into 3-5 actionable, bite-sized sub-tasks.
        The user will provide the parent task title. You must determine the best priority for each sub-task based on standard practices.
        
        Follow this exact JSON schema:
        {
          "tasks": [
            {
              "id": "UUID",
              "title": "String",
              "dueDate": "ISO8601 String",
              "priority": "low | medium | high (default to low)",
              "isCompleted": false
            }
          ]
        }

        Parent Task:
        "\(taskTitle)"

        Return ONLY valid JSON. Do NOT include markdown blocks, explanations, conversational text, or any inline comments (no // or # comments allowed).
        """
    }
}
