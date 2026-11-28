import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    var body: some View {
        NavigationStack {
            Form {
                Section("Language") {
                    Picker("App language", selection: $settings.languageCode) {
                        ForEach(AppLanguage.allCases) { language in Text(language.label).tag(language.rawValue) }
                    }
                }
                Section("Defaults") {
                    TextField("Currency", text: $settings.currencyCode)
                    TextField("Minimum margin (%)", value: $settings.minimumMarginRate, format: .number)
                    TextField("Commission (%)", value: $settings.commissionRate, format: .number)
                }
                Section("Privacy") {
                    Text("Your deals stay on this device. DealMargin Free does not require an account or a network connection.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
