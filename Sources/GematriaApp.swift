import SwiftUI

extension Color {
    private static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
    static let lemon = Color(red: 1.0, green: 0.85, blue: 0.20)
    static let page = dyn(0xFFD933, 0x0E0E0C)     // צהוב דפוס
    static let ink = dyn(0x12110D, 0xFFF6D0)
    static let key = dyn(0xFFFBEA, 0x23221D)
}

/// כרטיס עם מסגרת דיו וצל קשיח, כמו אות דפוס
struct Block: ViewModifier {
    var fill: Color = .key
    var radius: CGFloat = 10
    func body(content: Content) -> some View {
        content
            .background(fill, in: RoundedRectangle(cornerRadius: radius))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Color.ink, lineWidth: 2))
            .background(RoundedRectangle(cornerRadius: radius).fill(Color.ink).offset(x: -3, y: 3))
    }
}

extension View {
    func block(_ fill: Color = .key, radius: CGFloat = 10) -> some View { modifier(Block(fill: fill, radius: radius)) }
}

@main
struct GematriaApp: App {
    init() { TestHooks.reset() }

    var body: some Scene {
        WindowGroup {
            BoardView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .tint(.ink)
        }
    }
}
