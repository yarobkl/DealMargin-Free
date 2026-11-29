import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("Language", settings.displayLanguageCode)) {
                    Picker(tr("App language", settings.displayLanguageCode), selection: $settings.languageCode) {
                        ForEach(AppLanguage.allCases) { language in Text(language == .system ? tr("Use device language", settings.displayLanguageCode) : language.label).tag(language.rawValue) }
                    }
                }.listRowBackground(AppTheme.surface)
                Section(tr("Defaults", settings.displayLanguageCode)) {
                    Picker(tr("Currency", settings.displayLanguageCode), selection: $settings.currencyCode) {
                        ForEach(Array(Set(["EUR", "USD", "XAF", "GBP", "XOF", "CAD", "CHF", "CDF", settings.currencyCode])).sorted(), id: \.self) { code in Text(code).tag(code) }
                    }
                    PercentageWheelRow(title: tr("Minimum margin", settings.displayLanguageCode),
                                       selection: Binding(get: { settings.minimumMarginRate * 100 }, set: { settings.minimumMarginRate = $0 / 100 }),
                                       languageCode: settings.displayLanguageCode)
                    PercentageWheelRow(title: tr("Commission", settings.displayLanguageCode),
                                       selection: Binding(get: { settings.commissionRate * 100 }, set: { settings.commissionRate = $0 / 100 }),
                                       languageCode: settings.displayLanguageCode)
                }.listRowBackground(AppTheme.surface)
                Section(tr("Privacy", settings.displayLanguageCode)) {
                    Text(tr("Your deals stay on this device. DealMargin Free does not require an account or a network connection.", settings.displayLanguageCode))
                        .foregroundStyle(.secondary)
                    if let policyURL = URL(string: "https://www.yaroconsulting.fr/dealmargin-privacy.html") {
                        Link(tr("Privacy policy", settings.displayLanguageCode), destination: policyURL)
                            .accessibilityIdentifier("dealMarginPrivacyPolicy")
                    }
                }.listRowBackground(AppTheme.surface)
            }
            .dealMarginListPalette()
            .tint(AppTheme.accent)
            .navigationTitle(tr("Settings", settings.displayLanguageCode))
        }
    }
}
