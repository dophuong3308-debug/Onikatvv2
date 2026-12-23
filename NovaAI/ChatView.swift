import SwiftUI

struct ChatView: View {
    @AppStorage("nova.chat.history") private var savedHistory = Data()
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
                            if messages.isEmpty {
                                EmptyChatView().padding(.top, 70)
                            }
                            ForEach(messages) { message in
                                HStack {
                                    if message.role == .user { Spacer(minLength: 44) }
                                    Text(message.text)
                                        .textSelection(.enabled)
                                        .padding(12)
                                        .background(message.role == .user ? Color.cyan.opacity(0.22) : Color.gray.opacity(0.16))
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                    if message.role == .assistant { Spacer(minLength: 44) }
                                }
                                .id(message.id)
                            }
                            if isSending {
                                HStack(spacing: 8) {
                                    ProgressView()
                                    Text("Nova AI đang xử lý…").font(.footnote).foregroundStyle(.secondary)
                                }.padding(.horizontal)
                            }
                        }.padding()
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
                if let errorText {
                    Text(errorText).font(.footnote).foregroundStyle(.orange).padding(.horizontal)
                }
                HStack(spacing: 10) {
                    TextField("Nhắn tin với Nova AI…", text: $draft, axis: .vertical)
                        .lineLimit(1...4).padding(11)
                        .background(Color.gray.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .onSubmit(send)
                    Button(action: send) {
                        Image(systemName: "arrow.up").font(.headline)
                            .frame(width: 44, height: 44)
                            .background(Color.cyan).foregroundStyle(.black).clipShape(Circle())
                    }
                    .disabled(isSending || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }.padding()
            }
            .navigationTitle("Nova AI")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        messages.removeAll()
                        errorText = nil
                        persist()
                    }) {
                        Label("Cuộc trò chuyện mới", systemImage: "square.and.pencil")
                    }
                }
            }
            .onAppear(perform: restore)
        }
    }

    private func restore() {
        guard messages.isEmpty, !savedHistory.isEmpty,
              let decoded = try? JSONDecoder().decode([ChatMessage].self, from: savedHistory) else { return }
        messages = decoded
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(messages) { savedHistory = data }
    }

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending else { return }
        draft = ""
        messages.append(ChatMessage(role: .user, text: text))
        persist()
        isSending = true
        errorText = nil
        Task {
            do {
                let reply = try await AIService.shared.send(text, history: messages)
                messages.append(ChatMessage(role: .assistant, text: reply))
                persist()
            } catch {
                errorText = error.localizedDescription
            }
            isSending = false
        }
    }
}

private struct EmptyChatView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles").font(.system(size: 42)).foregroundStyle(.cyan)
            Text("Xin chào! Mình là Nova AI.").font(.title3.bold())
            Text("Nhập câu hỏi để bắt đầu. Cần cấu hình máy chủ AI HTTPS trong Cài đặt để nhận câu trả lời trực tuyến.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity).padding()
    }
}
