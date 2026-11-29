import SwiftUI
import UIKit

enum AppTheme {
    static let background = adaptive(light: 0xF6F1E7, dark: 0x161B1A)
    static let surface = adaptive(light: 0xFFFCF5, dark: 0x252B29)
    static let insetSurface = adaptive(light: 0xEEE8DB, dark: 0x303833)
    static let ink = adaptive(light: 0x202522, dark: 0xF6F1E7)
    static let accent = adaptive(light: 0x176043, dark: 0x83CBA5)
    static let actionFill = Color(uiColor: rgb(0x176043))
    static let safe = adaptive(light: 0x176043, dark: 0x83CBA5)
    static let review = adaptive(light: 0x8A430B, dark: 0xFFB46E)
    static let risky = adaptive(light: 0xA52C36, dark: 0xFF818A)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            rgb(traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    private static func rgb(_ h: UInt32) -> UIColor {
        UIColor(red: CGFloat((h >> 16) & 0xff) / 255,
                green: CGFloat((h >> 8) & 0xff) / 255,
                blue: CGFloat(h & 0xff) / 255,
                alpha: 1)
    }
}

extension View {
    func dealMarginNavigationPalette() -> some View {
        self.toolbarBackground(AppTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }

    func dealMarginListPalette() -> some View {
        self.scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .dealMarginNavigationPalette()
    }
}
