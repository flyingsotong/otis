import SwiftUI
#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif

enum OtisAppearanceMode: String, CaseIterable, Identifiable, Sendable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

struct CraftPalette: Sendable {
    let isDark: Bool

    var frame: Color {
        #if os(iOS)
        isDark ? Color(hex: 0x18181A) : Color(hex: 0xEFEFF1)
        #else
        isDark ? Color(hex: 0x1E1E20) : Color(hex: 0xEFEFF1)
        #endif
    }
    var sheet: Color {
        #if os(iOS)
        isDark ? Color(hex: 0x232326) : Color(hex: 0xFAFAFB)
        #else
        isDark ? Color(hex: 0x252528) : Color(hex: 0xFAFAFB)
        #endif
    }
    var sheetPure: Color { isDark ? Color(hex: 0x2B2B2F) : Color(hex: 0xFFFFFF) }
    var tabPill: Color { isDark ? Color(hex: 0x2E2E32) : Color(hex: 0xFFFFFF) }
    var navActive: Color { isDark ? Color.white.opacity(0.085) : Color.black.opacity(0.055) }
    var navHover: Color { isDark ? Color.white.opacity(0.045) : Color.black.opacity(0.032) }
    var pillBg: Color { isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.042) }
    var pillActive: Color { isDark ? Color.white.opacity(0.13) : Color.black.opacity(0.072) }
    var hairline: Color { isDark ? Color.white.opacity(0.075) : Color.black.opacity(0.055) }
    var checkBorder: Color { isDark ? Color(hex: 0x636366) : Color(hex: 0xB4B4B9) }
    var ink: Color { isDark ? Color(hex: 0xF5F5F7) : Color(hex: 0x141416) }
    var ink2: Color { isDark ? Color(hex: 0xB8B8BE) : Color(hex: 0x3C3C43) }
    var ink3: Color { isDark ? Color(hex: 0x8E8E93) : Color(hex: 0x6E6E73) }
    var ink4: Color { isDark ? Color(hex: 0x48484A) : Color(hex: 0xAEAEB2) }
    var todayBlue: Color { isDark ? Color(hex: 0x3898FF) : Color(hex: 0x007AFF) }
    var overdueRed: Color { isDark ? Color(hex: 0xFF6961) : Color(hex: 0xD93829) }
    var plusBg: Color { isDark ? Color(hex: 0xF5F5F7) : Color(hex: 0x3A3A3C) }
    var plusInk: Color { isDark ? Color(hex: 0x18181A) : Color(hex: 0xFFFFFF) }
    var green: Color { isDark ? Color(hex: 0x4ADE80) : Color(hex: 0x22A06B) }

    var sheetStroke: Color { isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.05) }
    var sheetShadowNear: Color { isDark ? Color.black.opacity(0.28) : Color.black.opacity(0.035) }
    var sheetShadowFar: Color { isDark ? Color.black.opacity(0.42) : Color.black.opacity(0.055) }
    var controlStroke: Color { isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.055) }
    var controlShadow: Color { isDark ? Color.black.opacity(0.26) : Color.black.opacity(0.045) }
}

extension View {
    /// Applies Apple Liquid Glass on macOS 26+ / iOS 26+ for floating chrome pills,
    /// with a clean Craft capsule fallback on earlier OS versions.
    @ViewBuilder
    func craftGlassCapsule(palette: CraftPalette, interactive: Bool = true) -> some View {
        #if os(macOS)
        if #available(macOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .capsule)
        } else {
            self.background(
                Capsule()
                    .fill(palette.sheetPure)
                    .shadow(color: palette.controlShadow, radius: 2, x: 0, y: 1)
                    .overlay(Capsule().strokeBorder(palette.controlStroke, lineWidth: 0.6))
            )
        }
        #elseif os(iOS)
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .capsule)
        } else {
            self.background(
                Capsule()
                    .fill(palette.sheetPure)
                    .shadow(color: palette.controlShadow, radius: 3, x: 0, y: 1)
                    .overlay(Capsule().strokeBorder(palette.controlStroke, lineWidth: 0.6))
            )
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func craftGlassCircle(palette: CraftPalette, interactive: Bool = true) -> some View {
        #if os(macOS)
        if #available(macOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .circle)
        } else {
            self.background(
                Circle()
                    .fill(palette.sheetPure)
                    .shadow(color: palette.controlShadow, radius: 2, x: 0, y: 1)
                    .overlay(Circle().strokeBorder(palette.controlStroke, lineWidth: 0.6))
            )
        }
        #elseif os(iOS)
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: .circle)
        } else {
            self.background(
                Circle()
                    .fill(palette.sheetPure)
                    .shadow(color: palette.controlShadow, radius: 3, x: 0, y: 1)
                    .overlay(Circle().strokeBorder(palette.controlStroke, lineWidth: 0.6))
            )
        }
        #else
        self
        #endif
    }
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
    var size: CGFloat = 15
    var cornerRadius: CGFloat = 4.5
    let action: () -> Void

    @State private var isHovering = false

    private var borderColor: Color {
        if isChecked { return palette.todayBlue }
        if isHovering { return palette.ink2 }
        switch priority {
        case 1: return palette.overdueRed.opacity(0.85)
        case 2: return Color.orange.opacity(0.85)
        case 3: return palette.todayBlue.opacity(0.8)
        default: return palette.checkBorder
        }
    }

    var body: some View {
        Button {
            #if os(iOS)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
            action()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(isChecked ? palette.todayBlue : Color.clear)
                    .frame(width: size, height: size)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: size >= 18 ? 1.5 : 1.3)
                    )
                if isChecked {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.56, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .contentShape(Rectangle().inset(by: -6))
        }
        .buttonStyle(.plain)
        #if os(macOS)
        .onHover { isHovering = $0 }
        #endif
    }
}

struct FractalsLogoView: View {
    var height: CGFloat = 11

    #if os(macOS)
    private static let cachedImage: NSImage? = {
        guard let url = Bundle.main.url(forResource: "fractals-logo", withExtension: "png"),
              let img = NSImage(contentsOfFile: url.path) else { return nil }
        img.isTemplate = true
        return img
    }()
    #elseif os(iOS)
    private static let cachedImage: UIImage? = {
        guard let url = Bundle.main.url(forResource: "fractals-logo", withExtension: "png"),
              let img = UIImage(contentsOfFile: url.path) else { return nil }
        return img.withRenderingMode(.alwaysTemplate)
    }()
    #endif

    var body: some View {
        #if os(macOS)
        if let img = Self.cachedImage {
            Image(nsImage: img)
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(height: height)
        }
        #elseif os(iOS)
        if let img = Self.cachedImage {
            Image(uiImage: img)
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(height: height)
        }
        #endif
    }
}

@MainActor
enum FractalsFeedback {
    static let email = "alan@fractals.sg"

    static func openMail() {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1"
        let subject = "Otis v\(version) Feedback"
            .addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "Otis%20Feedback"
        guard let url = URL(string: "mailto:\(email)?subject=\(subject)") else { return }
        #if os(macOS)
        NSWorkspace.shared.open(url)
        #elseif os(iOS) && !OTIS_EXTENSION
        UIApplication.shared.open(url)
        #endif
    }
}

// MARK: - Task Link Detection & Clickable Rendering

struct OTDetectedLink: Identifiable, Hashable, Sendable {
    let id: String
    let label: String
    let url: URL
}

enum OTLinkHelper {
    private static let markdownLinkPattern = #"\[([^\]]+)\]\((https?://[^\s\)]+|mailto:[^\s\)]+)\)"#

    /// Builds an `AttributedString` where both Markdown links `[label](url)` and raw URLs
    /// (`https://...`, `www....`, bare domains, `mailto:...`) are directly clickable in SwiftUI `Text`.
    static func attributedText(_ raw: String, linkColor: Color) -> AttributedString {
        guard !raw.isEmpty else { return AttributedString("") }

        let ns = raw as NSString
        let fullRange = NSRange(location: 0, length: ns.length)

        var result = AttributedString()
        var cursor = 0

        if let regex = try? NSRegularExpression(pattern: markdownLinkPattern) {
            let matches = regex.matches(in: raw, range: fullRange)
            for match in matches {
                guard match.range.location >= cursor else { continue }
                if match.range.location > cursor {
                    let plainSlice = ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
                    result.append(linkifyPlainText(plainSlice, linkColor: linkColor))
                }
                let label = ns.substring(with: match.range(at: 1))
                let urlStr = ns.substring(with: match.range(at: 2))
                if let url = URL(string: urlStr) {
                    var linkAttr = AttributedString(label)
                    linkAttr.link = url
                    linkAttr.foregroundColor = linkColor
                    linkAttr.underlineStyle = .single
                    result.append(linkAttr)
                } else {
                    result.append(AttributedString(ns.substring(with: match.range)))
                }
                cursor = match.range.location + match.range.length
            }
        }

        if cursor < ns.length {
            let tail = ns.substring(with: NSRange(location: cursor, length: ns.length - cursor))
            result.append(linkifyPlainText(tail, linkColor: linkColor))
        }

        return result
    }

    private static func linkifyPlainText(_ text: String, linkColor: Color) -> AttributedString {
        var attr = AttributedString(text)
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return attr
        }
        let ns = text as NSString
        let matches = detector.matches(in: text, range: NSRange(location: 0, length: ns.length))
        for match in matches {
            guard let url = match.url,
                  let swiftRange = Range(match.range, in: text),
                  let attrStart = AttributedString.Index(swiftRange.lowerBound, within: attr),
                  let attrEnd = AttributedString.Index(swiftRange.upperBound, within: attr) else {
                continue
            }
            attr[attrStart..<attrEnd].link = url
            attr[attrStart..<attrEnd].foregroundColor = linkColor
            attr[attrStart..<attrEnd].underlineStyle = .single
        }
        return attr
    }

    /// Extracts all unique links (Markdown + raw URLs) in order of appearance.
    static func extractLinks(from text: String) -> [OTDetectedLink] {
        guard !text.isEmpty else { return [] }
        let ns = text as NSString
        let fullRange = NSRange(location: 0, length: ns.length)

        var seen = Set<String>()
        var links: [OTDetectedLink] = []
        var occupiedRanges: [NSRange] = []

        if let regex = try? NSRegularExpression(pattern: markdownLinkPattern) {
            for match in regex.matches(in: text, range: fullRange) {
                let label = ns.substring(with: match.range(at: 1))
                let urlStr = ns.substring(with: match.range(at: 2))
                occupiedRanges.append(match.range)
                if let url = URL(string: urlStr), seen.insert(url.absoluteString).inserted {
                    links.append(OTDetectedLink(id: url.absoluteString, label: label, url: url))
                }
            }
        }

        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            for match in detector.matches(in: text, range: fullRange) {
                let overlapsMarkdown = occupiedRanges.contains { NSIntersectionRange($0, match.range).length > 0 }
                guard !overlapsMarkdown, let url = match.url else { continue }
                if seen.insert(url.absoluteString).inserted {
                    links.append(OTDetectedLink(id: url.absoluteString, label: displayLabel(for: url), url: url))
                }
            }
        }

        return links
    }

    static func displayLabel(for url: URL) -> String {
        if url.scheme?.lowercased() == "mailto" {
            return url.absoluteString.replacingOccurrences(of: "mailto:", with: "")
        }
        var host = url.host ?? url.absoluteString
        if host.hasPrefix("www.") { host.removeFirst(4) }
        let path = url.path
        if path.isEmpty || path == "/" {
            return host
        }
        let trimmedPath = path.count > 24 ? String(path.prefix(24)) + "…" : path
        return host + trimmedPath
    }
}

struct TaskLinkPills: View {
    let links: [OTDetectedLink]
    let palette: CraftPalette
    var fontSize: CGFloat = 11.5

    var body: some View {
        if !links.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(links) { item in
                        Link(destination: item.url) {
                            HStack(spacing: 4) {
                                Image(systemName: "link")
                                    .font(.system(size: fontSize - 1, weight: .medium))
                                Text(item.label)
                                    .font(.system(size: fontSize, weight: .medium))
                                    .lineLimit(1)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: fontSize - 2.5, weight: .semibold))
                                    .opacity(0.75)
                            }
                            .foregroundStyle(palette.todayBlue)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4.5)
                            .background(
                                Capsule()
                                    .fill(palette.todayBlue.opacity(palette.isDark ? 0.16 : 0.10))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
