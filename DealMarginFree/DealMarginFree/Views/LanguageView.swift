import SwiftData
import SwiftUI

struct LanguageView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedLanguage: AppLanguage = .system
    private var displayLanguage: String {
        AppSettings.resolveLanguage(selectedLanguage.rawValue, preferredLanguages: Locale.preferredLanguages)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Spacer()
            Text("DealMargin Free")
                .font(.system(size: 38, weight: .bold, design: .rounded))
            Text(tr("Know your deal before you say yes.", displayLanguage))
                .font(.title3)
                .foregroundStyle(.secondary)
            VStack(spacing: 12) {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        selectedLanguage = language
                    } label: {
                        HStack {
                            Text(language == .system ? tr("Use device language", displayLanguage) : language.label)
                            Spacer()
                            Image(systemName: selectedLanguage == language ? "checkmark.circle.fill" : "circle")
                        }
                        .padding()
                        .background(selectedLanguage == language ? AppTheme.accent.opacity(0.12) : AppTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
            Button(tr("Continue", displayLanguage)) {
                modelContext.insert(AppSettings(languageCode: selectedLanguage.rawValue, currencyCode: Locale.current.currency?.identifier ?? (displayLanguage == "fr" ? "EUR" : "USD")))
            }
            .buttonStyle(.borderedProminent).tint(AppTheme.actionFill).foregroundStyle(.white)
            .frame(maxWidth: .infinity)
        }
        .padding(24)
        .background(AppTheme.background.ignoresSafeArea())
        .foregroundStyle(AppTheme.ink)
        #if DEBUG
        .onAppear { if StoreCapture.screen == "welcome" {
                selectedLanguage = StoreCapture.language == "en" ? .english : .french
            } }
        #endif
    }
}

