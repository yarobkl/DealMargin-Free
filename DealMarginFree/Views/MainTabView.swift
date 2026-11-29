import SwiftUI

struct MainTabView: View {
    let settings: AppSettings

    @State private var tab = "new"

    var body: some View {
        TabView(selection: $tab) {
            NewDealView(settings: settings)
                .tabItem { Label(tr("New Deal", settings.displayLanguageCode), systemImage: "plus.circle") }.tag("new")
            SavedDealsView(settings: settings)
                .tabItem { Label(tr("Saved Deals", settings.displayLanguageCode), systemImage: "tray.full") }.tag("saved")
            SettingsView(settings: settings)
                .tabItem { Label(tr("Settings", settings.displayLanguageCode), systemImage: "gearshape") }.tag("settings")
        }
        .environment(\.locale, Locale(identifier: settings.displayLanguageCode))
        .tint(AppTheme.accent)
        .toolbarBackground(AppTheme.background, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        #if DEBUG
        .onAppear {
            if let page = StoreCapture.screen, ["saved", "settings"].contains(page) {
                tab = page
            }
        }
        #endif
    }
}

