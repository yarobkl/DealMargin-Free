import SwiftUI

struct MainTabView: View {
    let settings: AppSettings

    var body: some View {
        TabView {
            NewDealView(settings: settings)
                .tabItem { Label(tr("New Deal", settings.displayLanguageCode), systemImage: "plus.circle") }
            SavedDealsView(settings: settings)
                .tabItem { Label(tr("Saved Deals", settings.displayLanguageCode), systemImage: "tray.full") }
            SettingsView(settings: settings)
                .tabItem { Label(tr("Settings", settings.displayLanguageCode), systemImage: "gearshape") }
        }
        .environment(\.locale, Locale(identifier: settings.displayLanguageCode))
        .tint(AppTheme.accent)
        .toolbarBackground(AppTheme.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
