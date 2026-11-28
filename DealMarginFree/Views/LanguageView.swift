import SwiftData
import SwiftUI

struct LanguageView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedLanguage: AppLanguage = .english

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Spacer()
            Text("DealMargin Free")
                .font(.system(size: 38, weight: .bold, design: .rounded))
            Text("Know your deal before you say yes.")
                .font(.title3)
                .foregroundStyle(.secondary)
            VStack(spacing: 12) {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        selectedLanguage = language
                    } label: {
                        HStack {
                            Text(language.label)
                            Spacer()
                            Image(systemName: selectedLanguage == language ? "checkmark.circle.fill" : "circle")
                        }
                        .padding()
                        .background(selectedLanguage == language ? AppTheme.accent.opacity(0.12) : Color.gray.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
            Button("Continue") {
                modelContext.insert(AppSettings(languageCode: selectedLanguage.rawValue))
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity)
        }
        .padding(24)
    }
}
