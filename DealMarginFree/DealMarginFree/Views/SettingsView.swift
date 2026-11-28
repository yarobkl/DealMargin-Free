import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings

    @FocusState private var editing: Bool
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
                    LabeledContent(tr("Minimum margin (%)", settings.languageCode)) {
                        TextField("0", value: Binding(get: { settings.minimumMarginRate * 100 }, set: { settings.minimumMarginRate = min(max($0, 0), 100) / 100 }), format: .number).keyboardType(.decimalPad).focused($editing).multilineTextAlignment(.trailing)
                    }
                    LabeledContent(tr("Commission (%)", settings.languageCode)) {
                        TextField("0", value: Binding(get: { settings.commissionRate * 100 }, set: { settings.commissionRate = min(max($0, 0), 100) / 100 }), format: .number).keyboardType(.decimalPad).focused($editing).multilineTextAlignment(.trailing)
                    }
                }
                Section(tr("Privacy", settings.languageCode)) {
                    Text(tr("Your deals stay on this device. DealMargin Free does not require an account or a network connection.", settings.languageCode))
                        .foregroundStyle(.secondary)
                }
            }
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button(tr("Done", settings.languageCode)) { editing = false } } }
            .navigationTitle(tr("Settings", settings.languageCode))
        }
    }
}
