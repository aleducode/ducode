import SwiftUI

/// Renderer de markdown ligero para mensajes del chat.
/// Soporta:
/// - Headers (#, ##, ###) → con jerarquía tipográfica clara
/// - Listas con `-`, `*`, `•` o numeradas
/// - Inline: **negrita**, *itálica*, `código`, [links](url)
/// - Code blocks con ``` (renderizados monoespaciados)
/// - Líneas en blanco como separadores de párrafo
struct MarkdownText: View {
    let raw: String
    var textColor: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(blocks) { block in
                render(block)
            }
        }
    }

    private var blocks: [MDBlock] {
        MarkdownParser.parse(raw)
    }

    @ViewBuilder
    private func render(_ block: MDBlock) -> some View {
        switch block.kind {
        case .heading(let level, let text):
            Text(inline(text))
                .font(headingFont(level: level))
                .foregroundStyle(textColor)
                .padding(.top, level == 1 ? 4 : 2)
        case .paragraph(let text):
            Text(inline(text))
                .font(.subheadline)
                .foregroundStyle(textColor)
                .fixedSize(horizontal: false, vertical: true)
        case .bullet(let items):
            VStack(alignment: .leading, spacing: 4) {
                ForEach(items.indices, id: \.self) { i in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(textColor.opacity(0.65))
                        Text(inline(items[i]))
                            .font(.subheadline)
                            .foregroundStyle(textColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        case .numbered(let items):
            VStack(alignment: .leading, spacing: 4) {
                ForEach(items.indices, id: \.self) { i in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(i + 1).")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(textColor.opacity(0.65))
                        Text(inline(items[i]))
                            .font(.subheadline)
                            .foregroundStyle(textColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        case .codeBlock(let code):
            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(textColor)
                    .padding(10)
            }
            .background(Color.black.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        case .quote(let text):
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(textColor.opacity(0.5))
                    .frame(width: 3)
                Text(inline(text))
                    .font(.subheadline.italic())
                    .foregroundStyle(textColor.opacity(0.85))
            }
        }
    }

    private func headingFont(level: Int) -> Font {
        switch level {
        case 1: return .title3.bold()
        case 2: return .headline
        default: return .subheadline.weight(.bold)
        }
    }

    private func inline(_ text: String) -> AttributedString {
        if let attr = try? AttributedString(
            markdown: text,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return attr
        }
        return AttributedString(text)
    }
}

// MARK: - Block model

struct MDBlock: Identifiable {
    let id = UUID()
    let kind: Kind

    enum Kind {
        case heading(level: Int, text: String)
        case paragraph(String)
        case bullet([String])
        case numbered([String])
        case codeBlock(String)
        case quote(String)
    }
}

// MARK: - Parser

enum MarkdownParser {
    static func parse(_ raw: String) -> [MDBlock] {
        var blocks: [MDBlock] = []
        let lines = raw.components(separatedBy: "\n")
        var i = 0

        var bulletBuffer: [String] = []
        var numberedBuffer: [String] = []

        func flushLists() {
            if !bulletBuffer.isEmpty {
                blocks.append(MDBlock(kind: .bullet(bulletBuffer)))
                bulletBuffer = []
            }
            if !numberedBuffer.isEmpty {
                blocks.append(MDBlock(kind: .numbered(numberedBuffer)))
                numberedBuffer = []
            }
        }

        while i < lines.count {
            let raw = lines[i]
            let line = raw.trimmingCharacters(in: .whitespaces)

            // Empty → flush lists
            if line.isEmpty {
                flushLists()
                i += 1
                continue
            }

            // Code block fence
            if line.hasPrefix("```") {
                flushLists()
                var code: [String] = []
                i += 1
                while i < lines.count, !lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    code.append(lines[i])
                    i += 1
                }
                blocks.append(MDBlock(kind: .codeBlock(code.joined(separator: "\n"))))
                i += 1 // skip closing fence
                continue
            }

            // Headings
            if let match = headingMatch(line) {
                flushLists()
                blocks.append(MDBlock(kind: .heading(level: match.level, text: match.text)))
                i += 1
                continue
            }

            // Quote
            if line.hasPrefix("> ") {
                flushLists()
                blocks.append(MDBlock(kind: .quote(String(line.dropFirst(2)))))
                i += 1
                continue
            }

            // Bullet list
            if line.hasPrefix("- ") || line.hasPrefix("* ") || line.hasPrefix("• ") {
                if !numberedBuffer.isEmpty {
                    flushLists()
                }
                let content = String(line.dropFirst(2))
                bulletBuffer.append(content)
                i += 1
                continue
            }

            // Numbered list
            if let numItem = numberedMatch(line) {
                if !bulletBuffer.isEmpty {
                    flushLists()
                }
                numberedBuffer.append(numItem)
                i += 1
                continue
            }

            // Paragraph (potentially multi-line until blank line)
            flushLists()
            var paragraph = [line]
            i += 1
            while i < lines.count {
                let next = lines[i].trimmingCharacters(in: .whitespaces)
                if next.isEmpty
                    || next.hasPrefix("#")
                    || next.hasPrefix("- ") || next.hasPrefix("* ") || next.hasPrefix("• ")
                    || numberedMatch(next) != nil
                    || next.hasPrefix("```")
                    || next.hasPrefix("> ") {
                    break
                }
                paragraph.append(next)
                i += 1
            }
            blocks.append(MDBlock(kind: .paragraph(paragraph.joined(separator: " "))))
        }

        flushLists()
        return blocks
    }

    private static func headingMatch(_ line: String) -> (level: Int, text: String)? {
        if line.hasPrefix("### ") { return (3, String(line.dropFirst(4))) }
        if line.hasPrefix("## ")  { return (2, String(line.dropFirst(3))) }
        if line.hasPrefix("# ")   { return (1, String(line.dropFirst(2))) }
        return nil
    }

    private static func numberedMatch(_ line: String) -> String? {
        // "1. ", "12. " etc.
        guard let first = line.first, first.isNumber else { return nil }
        if let dotRange = line.range(of: ". ") {
            let prefix = line[line.startIndex..<dotRange.lowerBound]
            if prefix.allSatisfy({ $0.isNumber }) {
                return String(line[dotRange.upperBound...])
            }
        }
        return nil
    }
}
