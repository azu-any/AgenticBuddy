import SwiftUI

struct ChatView: View {
    @Bindable var brainDumpVM: BrainDumpViewModel
    @State private var vm = ChatViewModel(mlxService: MLXService())
    
    init(brainDumpVM: BrainDumpViewModel) {
        self.brainDumpVM = brainDumpVM
        _vm = State(initialValue: ChatViewModel(mlxService: MLXService(), brainDumpVM: brainDumpVM))
    }
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                ConversationView(messages: vm.messages)
                
                HStack {
                    PromptField(
                        prompt: $vm.prompt,
                        sendButtonAction: vm.generate,
                        // Only show media button for vision-capable models
                        mediaButtonAction: vm.selectedModel.isVisionModel
                            ? {
                                vm.mediaSelection.isShowing = true
                            } : nil
                    )
                    .padding()
                }
            }
            .navigationTitle("Assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    ChatView(brainDumpVM: BrainDumpViewModel())
}
