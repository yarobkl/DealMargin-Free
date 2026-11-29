import SwiftData
import SwiftUI

@main
struct DealMarginFreeApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if StoreCapture.screen != nil {
                RootView().modelContainer(for: [Deal.self, AppSettings.self], inMemory: true)
            } else {
                RootView().modelContainer(for: [Deal.self, AppSettings.self])
            }
            #else
            RootView().modelContainer(for: [Deal.self, AppSettings.self])
            #endif
        }
    }
}

struct RootView: View {
    @Query private var settings: [AppSettings]
    @Environment(\.modelContext) private var context

    var body: some View {
        Group {
            if let appSettings = settings.first, !appSettings.languageCode.isEmpty {
                MainTabView(settings: appSettings)
            } else {
                LanguageView()
            }
        }
        #if DEBUG
        .task {
            guard let page = StoreCapture.screen, page != "welcome", settings.isEmpty else { return }
            let fixtureSettings = AppSettings(languageCode: StoreCapture.language, currencyCode: StoreCapture.quote.currencyCode,
                                              minimumMarginRate: 0.25, commissionRate: 0.05)
            context.insert(fixtureSettings)
            let quote = StoreCapture.quote
            let result = DealCalculator().calculate(quote)
            context.insert(Deal(input: quote, result: result, name: StoreCapture.localized("Équipement du showroom", "Showroom equipment"),
                                clientName: StoreCapture.localized("Atelier Horizon (démo)", "Horizon Studio (demo)")))
            var secondQuote = quote
            secondQuote.listPrice = 8000
            secondQuote.costPrice = 4700
            context.insert(Deal(input: secondQuote, result: DealCalculator().calculate(secondQuote),
                                name: StoreCapture.localized("Aménagement du bureau", "Office fit-out"),
                                clientName: StoreCapture.localized("Atelier Horizon (démo)", "Horizon Studio (demo)")))
            try? context.save()
        }
        #endif
    }
}

#if DEBUG
enum StoreCapture {
    static var screen: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-store-capture"), args.indices.contains(index + 1) else { return nil }
        return args[index + 1]
    }
    static var language: String {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-store-language"), args.indices.contains(index + 1) else { return "fr" }
        return args[index + 1] == "en" ? "en" : "fr"
    }
    static func localized(_ fr: String, _ en: String) -> String { language == "en" ? en : fr }
    static var quote: DealInput {
        DealInput(currencyCode: localized("EUR", "USD"), listPrice: 10000, costPrice: 6000, quantity: 1,
                  discountRate: 0.05, commissionRate: 0.05, minimumMarginRate: 0.25)
    }
    static let resultScreens = ["result", "intelligence", "simulator", "comparison", "coach", "video", "coach-format", "save"]
}
#endif
