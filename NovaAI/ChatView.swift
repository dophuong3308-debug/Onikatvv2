import SwiftUI

struct ChatView: View {
    @AppStorage("nova.chat.history") private var savedHistory = Data()
    @State private var messages: [ChatMessage] = []
    @State private var draft = ""
    @State private var isSending = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                VStack(spacing: 0) {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 16) {
                                if messages.isEmpty {
                                    EmptyChatView().padding(.top, 48)
                                }
                                ForEach(messages) { message in
                                    HStack(alignment: .bottom) {
                                        if message.role == .user { Spacer(minLength: 16) }
                                        Text(message.text)
                                            .font(.system(size: 19))
                                            .lineSpacing(4)
                                            .textSelection(.enabled)
                                            .padding(.horizontal, 17)
                                            .padding(.vertical, 15)
                                            .frame(maxWidth: min(geometry.size.width * 0.88, 620), alignment: message.role == .user ? .trailing : .leading)
                                            .background(message.role == .user ? Color.cyan.opacity(0.24) : Color.gray.opacity(0.18))
                                            .clipShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
                                        if message.role == .assistant { Spacer(minLength: 16) }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .id(message.id)
                                }
                                if isSending {
                                    HStack(spacing: 10) {
                                        ProgressView()
                                        Text("Nova AI đang xử lý…").font(.system(size: 16)).foregroundStyle(.secondary)
                                    }.padding(.horizontal, 16)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 18)
                            .frame(maxWidth: .infinity)
                        }
                        .onChange(of: messages.count) { _ in
                            if let last = messages.last {
                                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                            }
                        }
                    }
                    if let errorText {
                        Text(errorText).font(.system(size: 15, weight: .medium)).foregroundStyle(.orange)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 18).padding(.vertical, 8)
                    }
                    HStack(alignment: .bottom, spacing: 12) {
                        TextField("Nhắn tin với Nova AI…", text: $draft, axis: .vertical)
                            .font(.system(size: 18)).lineLimit(1...5)
                            .padding(.horizontal, 16).padding(.vertical, 14)
                            .background(Color.gray.opacity(0.14))
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .onSubmit(send)
                        Button(action: send) {
                            Image(systemName: "arrow.up").font(.system(size: 20, weight: .bold))
                                .frame(width: 52, height: 52).background(Color.cyan)
                                .foregroundStyle(.black).clipShape(Circle())
                        }
                        .disabled(isSending || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle("Nova AI")
            .navigationBarTitleDisplayMode(.inline)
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
        VStack(spacing: 16) {
            Image(systemName: "sparkles").font(.system(size: 54)).foregroundStyle(.cyan)
            Text("Xin chào! Mình là Nova AI.").font(.system(size: 25, weight: .bold))
            Text("Nhập câu hỏi để bắt đầu. Cần cấu hình máy chủ AI HTTPS trong Cài đặt để nhận câu trả lời trực tuyến.")
                .font(.system(size: 17)).multilineTextAlignment(.center)
                .foregroundStyle(.secondary).lineSpacing(4)
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 22).padding(.vertical, 18)
    }
}
