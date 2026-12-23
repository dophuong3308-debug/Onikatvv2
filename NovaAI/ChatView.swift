import SwiftUI

struct ChatView: View {
    @State private var messages: [ChatMessage] = []
    @State private var draft = ""
    @State private var isSending = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if messages.isEmpty { EmptyChatView().padding(.top, 70) }
                            ForEach(messages) { message in
                                HStack {
                                    if message.role == .user { Spacer(minLength: 44) }
                                    Text(message.text)
                                        .padding(12)
                                        .background(message.role == .user ? Color.cyan.opacity(0.22) : Color.white.opacity(0.09))
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                    if message.role == .assistant { Spacer(minLength: 44) }
                                }
                                .id(message.id)
                            }
                        }.padding()
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                    }
                }
                if let errorText {
                    Text(errorText).font(.footnote).foregroundStyle(.orange).padding(.horizontal)
                }
                HStack(spacing: 10) {
                    TextField("Message Nova AI…", text: $draft, axis: .vertical)
                        .lineLimit(1...4).padding(11)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                    Button(action: send) {
                        Image(systemName: isSending ? "hourglass" : "arrow.up")
                            .font(.headline).frame(width: 42, height: 42)
                            .background(Color.cyan).foregroundStyle(.black).clipShape(Circle())
                    }
                    .disabled(isSending || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }.padding()
            }
            .navigationTitle("Nova AI")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New") { messages.removeAll(); errorText = nil }
                }
            }
        }
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        draft = ""
        messages.append(ChatMessage(role: .user, text: text))
        isSending = true
        errorText = nil
        Task {
            do {
                let reply = try await AIService.shared.send(text, history: messages)
                messages.append(ChatMessage(role: .assistant, text: reply))
            } catch { errorText = error.localizedDescription }
            isSending = false
        }
    }
}

private struct EmptyChatView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles").font(.system(size: 42)).foregroundStyle(.cyan)
            Text("Start a conversation").font(.title3.bold())
            Text("Ask Nova AI anything. Connect an AI backend to enable live responses.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding()
    }
}
