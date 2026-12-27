import SwiftUI
import AppKit

struct CraftPalette {
    let isDark: Bool

    var frame: Color { isDark ? Color(hex: 0x1E1E20) : Color(hex: 0xEFEFF1) }
    var sheet: Color { isDark ? Color(hex: 0x252528) : Color(hex: 0xFAFAFB) }
    var sheetPure: Color { isDark ? Color(hex: 0x2A2A2E) : Color(hex: 0xFFFFFF) }
    var tabPill: Color { isDark ? Color(hex: 0x2E2E32) : Color(hex: 0xFFFFFF) }
    var navActive: Color { isDark ? Color.white.opacity(0.085) : Color.black.opacity(0.055) }
    var navHover: Color { isDark ? Color.white.opacity(0.045) : Color.black.opacity(0.032) }
    var pillBg: Color { isDark ? Color.white.opacity(0.065) : Color.black.opacity(0.042) }
    var pillActive: Color { isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.068) }
    var hairline: Color { isDark ? Color.white.opacity(0.075) : Color.black.opacity(0.055) }
    var checkBorder: Color { isDark ? Color(hex: 0x636366) : Color(hex: 0xB4B4B9) }
    var ink: Color { isDark ? Color(hex: 0xF5F5F7) : Color(hex: 0x1D1D1F) }
    var ink2: Color { isDark ? Color(hex: 0xAEAEB2) : Color(hex: 0x515154) }
    var ink3: Color { Color(hex: 0x8E8E93) }
    var ink4: Color { isDark ? Color(hex: 0x48484A) : Color(hex: 0xC7C7CC) }
    var todayBlue: Color { isDark ? Color(hex: 0x3898FF) : Color(hex: 0x007AFF) }
    var overdueRed: Color { isDark ? Color(hex: 0xFF6961) : Color(hex: 0xD93829) }
    var plusBg: Color { isDark ? Color(hex: 0xE5E5EA) : Color(hex: 0x3A3A3C) }
    var plusInk: Color { isDark ? Color(hex: 0x1C1C1E) : Color(hex: 0xFFFFFF) }
    var green: Color { isDark ? Color(hex: 0x4ADE80) : Color(hex: 0x22A06B) }

    var sheetStroke: Color { isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05) }
    var sheetShadowNear: Color { isDark ? Color.black.opacity(0.28) : Color.black.opacity(0.035) }
    var sheetShadowFar: Color { isDark ? Color.black.opacity(0.42) : Color.black.opacity(0.055) }
    var controlStroke: Color { isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.055) }
    var controlShadow: Color { isDark ? Color.black.opacity(0.26) : Color.black.opacity(0.045) }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }

    init?(hexString: String) {
        let cleaned = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let val = UInt(cleaned, radix: 16) else { return nil }
        self.init(hex: val)
    }
}

struct CraftCheckbox: View {
    let isChecked: Bool
    let priority: Int
    let palette: CraftPalette
    let action: () -> Void

    @State private var isHovering = false

    private var borderColor: Color {
        if isChecked { return palette.todayBlue }
        if isHovering { return palette.ink2 }
        switch priority {
        case 1: return palette.overdueRed.opacity(0.85)
        case 2: return Color.orange.opacity(0.8)
        case 3: return palette.todayBlue.opacity(0.75)
        default: return palette.checkBorder
        }
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(isChecked ? palette.todayBlue : Color.clear)
                    .frame(width: 15, height: 15)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: 1.3)
                    )
                if isChecked {
                    Image(systemName: "checkmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

struct FractalsLogoView: View {
    var height: CGFloat = 11

    private static let cachedImage: NSImage? = {
        guard let url = Bundle.main.url(forResource: "fractals-logo", withExtension: "png"),
              let img = NSImage(contentsOf: url) else { return nil }
        img.isTemplate = true
        return img
    }()

    var body: some View {
        if let img = Self.cachedImage {
            Image(nsImage: img)
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(height: height)
        }
    }
}

enum FractalsFeedback {
    static let email = "alan@fractals.sg"

    static func openMail() {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let subject = "Otis v\(version) Feedback"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Otis%20Feedback"
        if let url = URL(string: "mailto:\(email)?subject=\(subject)") {
            NSWorkspace.shared.open(url)
        }
    }
}
