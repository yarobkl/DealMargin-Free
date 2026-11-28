import SwiftData
import SwiftUI

@main
struct DealMarginFreeApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Deal.self, AppSettings.self])
    }
}

struct RootView: View {
    @Query private var settings: [AppSettings]

    var body: some View {
        if let appSettings = settings.first, !appSettings.languageCode.isEmpty {
            MainTabView(settings: appSettings)
        } else {
            LanguageView()
        }
    }
}
