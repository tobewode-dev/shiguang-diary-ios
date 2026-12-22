import SwiftUI

struct TemplateGallerySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette
    let onSelectTemplate: (WritingTemplate) -> Void

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("选择一份模板快速开始，或作为灵感骨架自由延展。")
                        .font(.system(size: 14))
                        .foregroundColor(palette.secondaryText)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(SampleData.templates) { template in
                            Button {
                                onSelectTemplate(template)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color(hex: template.colorHex).opacity(0.14))
                                            .frame(width: 42, height: 42)
                                        Image(systemName: template.icon)
                                            .font(.system(size: 19, weight: .semibold))
                                            .foregroundColor(Color(hex: template.colorHex))
                                    }

                                    Text(template.name)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(palette.primaryText)

                                    Text(template.summary)
                                        .font(.system(size: 12))
                                        .foregroundColor(palette.secondaryText)
                                        .lineSpacing(3)
                                        .multilineTextAlignment(.leading)

                                    Spacer(minLength: 4)

                                    HStack(spacing: 4) {
                                        Text(template.suggestedMood.emoji)
                                            .font(.system(size: 11))
                                        Text(template.suggestedMood.label)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(Color(hex: template.colorHex))
                                    }
                                }
                                .frame(maxWidth: .infinity, minHeight: 152, alignment: .topLeading)
                                .editorialCard(padding: 14, cornerRadius: 18)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("写作模板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

struct PromptPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var palette
    let onSelectPrompt: (DailyPrompt) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(SampleData.dailyPrompts) { prompt in
                        Button {
                            onSelectPrompt(prompt)
                            dismiss()
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(palette.accent.opacity(0.12))
                                        .frame(width: 38, height: 38)
                                    Image(systemName: prompt.icon)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(palette.accent)
                                }
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(prompt.category)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(palette.accent)
                                    Text(prompt.question)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(palette.primaryText)
                                        .lineSpacing(4)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(palette.accent.opacity(0.7))
                            }
                            .editorialCard(padding: 14, cornerRadius: 16)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("灵感提问库")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
