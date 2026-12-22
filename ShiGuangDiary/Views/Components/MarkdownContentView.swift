import SwiftUI

struct MarkdownContentView: View {
    @Environment(\.palette) private var palette
    let text: String
    let fontDesign: Font.Design
    let fontSize: Double
    var onToggleCheckbox: ((Int, Bool) -> Void)? = nil

    var body: some View {
        let lines = text.components(separatedBy: "\n")
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                renderLine(line, lineIndex: idx)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func renderLine(_ raw: String, lineIndex: Int) -> some View {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)

        if trimmed.isEmpty {
            Spacer().frame(height: 4)
        } else if trimmed == "---" || trimmed == "***" {
            Rectangle()
                .fill(palette.border)
                .frame(height: 1)
                .padding(.vertical, 6)
        } else if trimmed.hasPrefix("## ") {
            Text(inlineMarkdown(String(trimmed.dropFirst(3))))
                .font(.system(size: fontSize + 3, weight: .bold, design: fontDesign))
                .foregroundColor(palette.primaryText)
                .padding(.top, 6)
        } else if trimmed.hasPrefix("# ") {
            Text(inlineMarkdown(String(trimmed.dropFirst(2))))
                .font(.system(size: fontSize + 6, weight: .bold, design: fontDesign))
                .foregroundColor(palette.primaryText)
                .padding(.top, 8)
        } else if trimmed.hasPrefix("> ") {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(palette.accent)
                    .frame(width: 3.5)
                Text(inlineMarkdown(String(trimmed.dropFirst(2))))
                    .font(.system(size: fontSize - 0.5, weight: .regular, design: fontDesign))
                    .italic()
                    .foregroundColor(palette.secondaryText)
                    .lineSpacing(6)
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfaceElevated.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        } else if trimmed.hasPrefix("- [x] ") || trimmed.hasPrefix("- [X] ") {
            checkboxRow(content: String(trimmed.dropFirst(6)), isChecked: true, lineIndex: lineIndex)
        } else if trimmed.hasPrefix("- [ ] ") {
            checkboxRow(content: String(trimmed.dropFirst(6)), isChecked: false, lineIndex: lineIndex)
        } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
            HStack(alignment: .top, spacing: 8) {
                Circle()
                    .fill(palette.accent)
                    .frame(width: 5, height: 5)
                    .padding(.top, fontSize * 0.52)
                Text(inlineMarkdown(String(trimmed.dropFirst(2))))
                    .font(.system(size: fontSize, weight: .regular, design: fontDesign))
                    .foregroundColor(palette.primaryText)
                    .lineSpacing(6)
            }
        } else {
            Text(inlineMarkdown(raw))
                .font(.system(size: fontSize, weight: .regular, design: fontDesign))
                .foregroundColor(palette.primaryText)
                .lineSpacing(7)
        }
    }

    private func checkboxRow(content: String, isChecked: Bool, lineIndex: Int) -> some View {
        Button {
            onToggleCheckbox?(lineIndex, !isChecked)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isChecked ? palette.accent : palette.secondaryText)
                    .padding(.top, 1)

                Text(inlineMarkdown(content))
                    .font(.system(size: fontSize, weight: .regular, design: fontDesign))
                    .foregroundColor(isChecked ? palette.secondaryText : palette.primaryText)
                    .strikethrough(isChecked, color: palette.secondaryText)
                    .lineSpacing(5)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .disabled(onToggleCheckbox == nil)
    }

    private func inlineMarkdown(_ value: String) -> AttributedString {
        if let parsed = try? AttributedString(
            markdown: value,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return parsed
        }
        return AttributedString(value)
    }
}
