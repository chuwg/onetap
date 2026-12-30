import SwiftUI

/// 크림색 바탕에 산호색 하나를 강조로 쓴다. 강조색은 바탕 위 글자로도 읽히는 명도로 맞춘다.
enum Theme {
    static let background = Color(light: 0xFBF5EC, dark: 0x1C1815)
    static let card = Color(light: 0xFFFDF9, dark: 0x2A2521)
    static let ink = Color(light: 0x3B302A, dark: 0xF3EAE0)
    static let subInk = Color(light: 0x75675D, dark: 0xB5A79B)
    static let accent = Color(light: 0xBF4B33, dark: 0xFF9F87)
    /// 큰 면과 점에만 쓴다. 작은 글자에 쓰면 흐려서 안 읽힌다.
    static let accentFill = Color(light: 0xDC6A50, dark: 0xFF9F87)
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x3A1810)
    static let accentSoft = Color(light: 0xFBE3D8, dark: 0x4A2F27)
    static let done = Color(light: 0x4F7A4C, dark: 0x9CC797)
    static let saturday = Color(light: 0x4A6FA5, dark: 0x9DBBE6)

    private static let listColors = [
        accent,
        Color(light: 0x8F6209, dark: 0xF0C368),
        done,
        Color(light: 0x2F7775, dark: 0x86CBC7),
        saturday,
        Color(light: 0x8A5485, dark: 0xDBA9D6),
    ]
    static let listColorCount = listColors.count

    static func color(ofWeekday day: Date, normal: Color) -> Color {
        switch Calendar.current.component(.weekday, from: day) {
        case 1: accent
        case 7: saturday
        default: normal
        }
    }

    static func color(of list: TaskList) -> Color {
        listColors[list.colorIndex % listColors.count]
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1
            )
        })
    }
}

extension View {
    func warmList() -> some View {
        scrollContentBackground(.hidden).background(Theme.background)
    }
}
