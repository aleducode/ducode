import SwiftUI

struct ChatBubbleView: View {
    let role: ChatRole
    let content: String
    let isStreaming: Bool

    init(role: ChatRole, content: String, isStreaming: Bool = false) {
        self.role = role
        self.content = content
        self.isStreaming = isStreaming
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if role == .user { Spacer(minLength: 50) }

            if role == .assistant {
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: [Color.orange, Color.pink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 28, height: 28)
                    Image(systemName: "sparkles")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                }
            }

            VStack(alignment: role == .user ? .trailing : .leading, spacing: 2) {
                if content.isEmpty && isStreaming {
                    TypingIndicator()
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(bubbleBackground)
                        .clipShape(bubbleShape)
                } else if role == .user {
                    Text(content)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(bubbleBackground)
                        .clipShape(bubbleShape)
                        .textSelection(.enabled)
                } else {
                    MarkdownText(raw: content)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(bubbleBackground)
                        .clipShape(bubbleShape)
                        .textSelection(.enabled)
                }
            }

            if role == .assistant { Spacer(minLength: 50) }
        }
    }

    @ViewBuilder
    private var bubbleBackground: some View {
        if role == .user {
            LinearGradient(colors: [.orange, .orange.opacity(0.85)], startPoint: .top, endPoint: .bottom)
        } else {
            Color(.secondarySystemGroupedBackground)
        }
    }

    private var bubbleShape: some Shape {
        UnevenRoundedRectangle(
            topLeadingRadius: 18,
            bottomLeadingRadius: role == .user ? 18 : 4,
            bottomTrailingRadius: role == .user ? 4 : 18,
            topTrailingRadius: 18
        )
    }
}

// MARK: - Typing indicator

struct TypingIndicator: View {
    @State private var animate = false

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<3) { i in
                Circle()
                    .fill(Color.secondary)
                    .frame(width: 7, height: 7)
                    .scaleEffect(animate ? 1.0 : 0.6)
                    .opacity(animate ? 1.0 : 0.4)
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(Double(i) * 0.15),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
    }
}
