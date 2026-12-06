import AppKit
import SwiftUI
import mINFOCore

enum AppThemePreference: String, CaseIterable, Identifiable {
    case light, dark, auto
    var id: String { rawValue }

    var label: String {
        switch self {
        case .light: return L.t("set.theme.light")
        case .dark: return L.t("set.theme.dark")
        case .auto: return L.t("set.theme.auto")
        }
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        case .auto: return nil
        }
    }
}

/// Palette Flat Round · rayon 12 · Pastel (sombre commun + clair sable avec accent orange sable).
enum Theme {
    private static func dynamic(_ dark: UInt32, _ light: UInt32, darkAlpha: CGFloat = 1, lightAlpha: CGFloat = 1) -> Color {
        Color(nsColor: dynamicNS(dark, light, darkAlpha: darkAlpha, lightAlpha: lightAlpha))
    }

    static func dynamicNS(_ dark: UInt32, _ light: UInt32, darkAlpha: CGFloat = 1, lightAlpha: CGFloat = 1) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let v = isDark ? dark : light
            let a = isDark ? darkAlpha : lightAlpha
            return NSColor(
                srgbRed: CGFloat((v >> 16) & 0xff) / 255,
                green: CGFloat((v >> 8) & 0xff) / 255,
                blue: CGFloat(v & 0xff) / 255,
                alpha: a
            )
        }
    }

    // Rayons Flat Round 12
    static let rPanel: CGFloat = 12
    static let rCard: CGFloat = 10
    static let rBtn: CGFloat = 9
    static let rRow: CGFloat = 10
    static let rIco: CGFloat = 8
    static let rSheet: CGFloat = 22

    // Surfaces (Sombre commun / Clair sable)
    static let bgNS = dynamicNS(0x131316, 0xece3d0)
    static let bg = Color(nsColor: bgNS)
    static let mainBg = dynamic(0x1c1c1f, 0xf7f1e3)
    static let sideBg = dynamic(0x232327, 0xf7f1e3)
    static let cardBg = dynamic(0x232327, 0xece3d0)
    static let floatBg = dynamic(0x2c2c31, 0xfbf7ec)
    static let sunken = dynamic(0x0c0c0e, 0xe6dcc4)

    static let control = dynamic(0xffffff, 0xe1d6bd, darkAlpha: 0.08, lightAlpha: 1)
    static let controlHover = dynamic(0xffffff, 0xd8cbae, darkAlpha: 0.14, lightAlpha: 1)
    static let rowHover = dynamic(0xffffff, 0x2b2619, darkAlpha: 0.07, lightAlpha: 0.06)
    static let rowSelected = dynamic(0xffffff, 0xdbcdae, darkAlpha: 0.14, lightAlpha: 1)
    static let diffRowBg = dynamic(0xffffff, 0x2b2619, darkAlpha: 0.035, lightAlpha: 0.045)

    static let sep = dynamic(0xffffff, 0x2b2619, darkAlpha: 0.09, lightAlpha: 0.13)
    static let sepStrong = dynamic(0xffffff, 0x2b2619, darkAlpha: 0.18, lightAlpha: 0.24)

    // Texte
    static let textStrong = dynamic(0xffffff, 0x1c180e)
    static let text = dynamic(0xf5f5f7, 0x2b2619)
    static let textMuted = dynamic(0x98989f, 0x5c533d)

    // Accent : bleu pastel en sombre, orange sable (#e78a4e) en clair sable
    static let accent = dynamic(0x84c2ff, 0xe78a4e)
    static let onAccent = dynamic(0x062847, 0x1c180e)
    static let accentText = dynamic(0x9bd0ff, 0xa8501c)

    // Marque mINFO (lettre minuscule 'm')
    static let brand = dynamic(0x7dd3e8, 0x0f748c)
    static let brandNS = dynamicNS(0x7dd3e8, 0x0f748c)

    // Pastels sémantiques
    static let pastelVid = dynamic(0x7dd3e8, 0x7dd3e8)
    static let pastelVidInk = dynamic(0x092c36, 0x0c3b47)

    static let pastelAud = dynamic(0x8ee6ad, 0x8ee6ad)
    static let pastelAudInk = dynamic(0x0e331c, 0x144d2a)
    static let pastelAudText = dynamic(0x8ee6ad, 0x144d2a)
    static let pastelAudBg = dynamic(0x8ee6ad, 0x8ee6ad, darkAlpha: 0.16, lightAlpha: 0.34)

    static let pastelGen = dynamic(0xb8a9ff, 0xb8a9ff)
    static let pastelGenInk = dynamic(0x20164d, 0x2c1f6b)

    static let pastelSub = dynamic(0xf9cf87, 0xf9cf87)
    static let pastelSubInk = dynamic(0x422804, 0x5c3804)
    static let pastelSubText = dynamic(0xf9cf87, 0x5c3804)
    static let pastelSubBg = dynamic(0xf9cf87, 0xf9cf87, darkAlpha: 0.16, lightAlpha: 0.40)

    static let pastelMkv = dynamic(0xe2a8f8, 0xe2a8f8)
    static let pastelMkvInk = dynamic(0x381147, 0x4c1a61)
    static let pastelMkvText = dynamic(0xe2a8f8, 0x4c1a61)
    static let pastelMkvBg = dynamic(0xe2a8f8, 0xe2a8f8, darkAlpha: 0.16, lightAlpha: 0.32)

    static func badgeColors(for kind: StreamKind) -> (bg: Color, fg: Color) {
        switch kind {
        case .video: return (pastelVid, pastelVidInk)
        case .audio: return (pastelAud, pastelAudInk)
        case .general: return (pastelGen, pastelGenInk)
        case .subtitle: return (pastelSub, pastelSubInk)
        case .image: return (pastelGen, pastelGenInk)
        }
    }

    static func fileBadgeColors(for file: MediaFile) -> (bg: Color, fg: Color) {
        let ext = file.fileExtension.uppercased()
        if ext == "MKV" || ext == "WEBM" { return (pastelMkv, pastelMkvInk) }
        switch file.category {
        case .video: return (pastelVid, pastelVidInk)
        case .audio: return (pastelAud, pastelAudInk)
        case .image: return (pastelGen, pastelGenInk)
        case .other: return (pastelSub, pastelSubInk)
        }
    }

    static func brandedTitle(_ name: String = "mINFO", size: CGFloat = 15, weight: Font.Weight = .bold) -> Text {
        var result = Text("")
        for ch in name {
            let piece = Text(String(ch))
                .font(.system(size: size, weight: ch.isLowercase ? .heavy : weight))
                .foregroundColor(ch.isLowercase ? brand : textStrong)
            result = result + piece
        }
        return result
    }
}

extension View {
    func flatRoundCard(radius: CGFloat = Theme.rCard, fill: Color = Theme.cardBg) -> some View {
        background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(fill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Theme.sep, lineWidth: 0.5)
        )
    }

    func flatRoundSheet() -> some View {
        presentationBackground(Theme.mainBg)
            .presentationCornerRadius(Theme.rSheet)
    }
}
