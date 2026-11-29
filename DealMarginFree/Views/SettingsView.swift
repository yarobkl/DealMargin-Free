import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            Form {
                Section(tr("Language", settings.languageCode)) {
                    Picker(tr("App language", settings.languageCode), selection: $settings.languageCode) {
                        ForEach(AppLanguage.allCases) { language in Text(language.label).tag(language.rawValue) }
                    }
                }
                Section(tr("Defaults", settings.languageCode)) {
                    Picker(tr("Currency", settings.languageCode), selection: $settings.currencyCode) {
                        ForEach(Array(Set(["EUR", "USD", "XAF", "GBP", "XOF", "CAD", "CHF", "CDF", settings.currencyCode])).sorted(), id: \.self) { code in Text(code).tag(code) }
                    }
                    PercentageWheelRow(title: tr("Minimum margin", settings.languageCode),
                                       selection: Binding(get: { settings.minimumMarginRate * 100 }, set: { settings.minimumMarginRate = $0 / 100 }),
                                       languageCode: settings.languageCode)
                    PercentageWheelRow(title: tr("Commission", settings.languageCode),
                                       selection: Binding(get: { settings.commissionRate * 100 }, set: { settings.commissionRate = $0 / 100 }),
                                       languageCode: settings.languageCode)
                }
                Section(tr("Privacy", settings.languageCode)) {
                    Text(tr("Your deals stay on this device. DealMargin Free does not require an account or a network connection.", settings.languageCode))
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(tr("Settings", settings.languageCode))
        }
    }
}
