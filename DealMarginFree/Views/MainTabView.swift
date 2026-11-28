import SwiftUI

struct MainTabView: View {
    let settings: AppSettings

    var body: some View {
        TabView {
            NewDealView(settings: settings)
                .tabItem { Label(tr("New Deal", settings.languageCode), systemImage: "plus.circle") }
            SavedDealsView(languageCode: settings.languageCode)
                .tabItem { Label(tr("Saved Deals", settings.languageCode), systemImage: "tray.full") }
            SettingsView(settings: settings)
                .tabItem { Label(tr("Settings", settings.languageCode), systemImage: "gearshape") }
        }
        .environment(\.locale, Locale(identifier: settings.languageCode))
        .tint(AppTheme.accent)
    }
}
