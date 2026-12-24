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
                            LazyVStack(alignment: .leading, spacing: 14) {
                                if messages.isEmpty {
                                    EmptyChatView()
                                        .frame(minHeight: max(geometry.size.height * 0.58, 360))
                                }
                                ForEach(messages) { message in
                                    HStack(alignment: .bottom) {
                                        if message.role == .user { Spacer(minLength: 4) }
                                        Text(message.text)
                                            .font(.system(size: 21))
                                            .lineSpacing(5)
                                            .textSelection(.enabled)
                                            .padding(.horizontal, 18)
                                            .padding(.vertical, 16)
                                            .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
                                            .background(message.role == .user ? Color.cyan.opacity(0.22) : Color(uiColor: .secondarySystemBackground))
                                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                        if message.role == .assistant { Spacer(minLength: 4) }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .id(message.id)
                                }
                                if isSending {
                                    HStack(spacing: 10) {
                                        ProgressView()
                                        Text("Nova AI đang xử lý…")
                                            .font(.system(size: 17))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.horizontal, 10)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity)
                        }
                        .onChange(of: messages.count) { _ in
                            if let last = messages.last {
                                withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                            }
                        }
                    }
                    if let errorText {
                        Text(errorText)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                    }
                    HStack(alignment: .bottom, spacing: 10) {
                        TextField("Nhắn tin với Nova AI…", text: $draft, axis: .vertical)
                            .font(.system(size: 20))
                            .lineLimit(1...6)
                            .padding(.horizontal, 17)
                            .padding(.vertical, 16)
                            .frame(minHeight: 60)
                            .background(Color(uiColor: .secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .onSubmit(send)
                        Button(action: send) {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 21, weight: .bold))
                                .frame(width: 60, height: 60)
                                .background(Color.cyan)
                                .foregroundStyle(.black)
                                .clipShape(Circle())
                        }
                        .disabled(isSending || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle("Nova AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        messages.removeAll()
                        errorText = nil
                        persist()
                    } label: {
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
        VStack(spacing: 18) {
            Image(systemName: "sparkles")
                .font(.system(size: 64, weight: .medium))
                .foregroundStyle(.cyan)
            Text("Xin chào! Mình là Nova AI.")
                .font(.system(size: 27, weight: .bold))
            Text("Hãy nhập câu hỏi để bắt đầu trò chuyện.")
                .font(.system(size: 18))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }
}