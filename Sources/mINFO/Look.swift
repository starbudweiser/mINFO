// Apparence réglable : police très lisible, taille du texte, taille de l'interface (Socle).
import AppKit
import CoreText
import SwiftUI

enum Look {
    static let family = "Atkinson Hyperlegible Next"
    static let textSizes: [Double] = [1, 1.15, 1.3, 1.5]
    nonisolated(unsafe) static var legible = false
    nonisolated(unsafe) static var textScale: CGFloat = 1

    private static let registered: Bool = {
        guard let url = Bundle.main.url(forResource: "AtkinsonHyperlegibleNext", withExtension: "ttf", subdirectory: "fonts") else { return false }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return NSFontManager.shared.availableMembers(ofFontFamily: family)?.isEmpty == false
    }()

    static func apply(legible on: Bool, textScale scale: Double) {
        legible = on && registered
        textScale = CGFloat(scale)
    }

    /// Mesure qui suit la taille du texte (colonnes et pastilles contenant du texte).
    static func t(_ value: CGFloat) -> CGFloat { (value * textScale).rounded() }
}

extension Font {
    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular, mono: Bool = false) -> Font {
        let s = size * Look.textScale
        if mono { return .system(size: s, weight: weight, design: .monospaced) }
        if Look.legible { return .custom(Look.family, fixedSize: s).weight(weight) }
        return .system(size: s, weight: weight)
    }
}

/// Boutons de fenêtre centrés sur la rangée de titre, à la taille choisie (contrat attendu par InterfaceZoom).
@MainActor
enum WindowChrome {
    static var scale: CGFloat = 1
    private static var height: CGFloat { 48 * scale }

    static func watch(_ window: NSWindow) {
        guard let container = window.standardWindowButton(.closeButton)?.superview?.superview else { return }
        container.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(forName: NSView.frameDidChangeNotification, object: container, queue: nil) { [weak window, weak container] _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if let window, let container, abs(container.frame.height - height) > 0.5 { placeButtons(window) }
                }
            }
        }
    }

    static func placeButtons(_ window: NSWindow) {
        guard !window.styleMask.contains(.fullScreen), let close = window.standardWindowButton(.closeButton),
              let container = close.superview?.superview else { return }
        container.frame = NSRect(x: 0, y: window.frame.height - height, width: window.frame.width, height: height)
        close.superview?.frame = container.bounds
        for (i, kind) in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].enumerated() {
            guard let button = window.standardWindowButton(kind) else { continue }
            button.setFrameOrigin(NSPoint(x: 14 + CGFloat(i) * 20, y: (height - button.frame.height) / 2))
        }
    }
}
