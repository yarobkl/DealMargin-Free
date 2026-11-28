import SwiftUI

struct MainTabView: View {
    let settings: AppSettings

    var body: some View {
        TabView {
            NewDealView(settings: settings)
                .tabItem { Label("New Deal", systemImage: "plus.circle") }
            SavedDealsView()
                .tabItem { Label("Saved Deals", systemImage: "tray.full") }
            SettingsView(settings: settings)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(AppTheme.accent)
    }
}
