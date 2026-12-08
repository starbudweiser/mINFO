import Cocoa
import FinderSync

@objc(mINFOFinderSync)
class FinderSync: FIFinderSync {
    private static let supportedExtensions: Set<String> = [
        "mov", "mp4", "m4v", "mkv", "webm", "mxf", "avi", "ts", "m2ts", "mts",
        "mpg", "mpeg", "wmv", "flv", "3gp", "ogv", "r3d", "braw", "dv", "vob",
        "wav", "flac", "mp3", "aac", "m4a", "aiff", "aif", "ogg", "opus",
        "wma", "alac", "caf", "ac3", "eac3", "dts", "mka", "wv",
        "png", "jpg", "jpeg", "heic", "heif", "webp", "tiff", "tif", "exr",
        "dng", "cr2", "cr3", "nef", "arw", "raf", "gif", "bmp", "avif", "psd"
    ]

    override init() {
        super.init()
        // Seule la racine « / » est surveillée : la surveillance couvre tous ses sous-dossiers, disques montés compris.
        // Ne jamais y ajouter les disques de /Volumes un par un : Finder remplacerait leur icône dans la barre latérale
        // par celle de mINFO.
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        guard menuKind == .contextualMenuForItems else { return nil }
        let items = selectedSupportedURLs()
        guard !items.isEmpty else { return nil }

        let menu = NSMenu(title: "")
        let item = NSMenuItem(title: Self.menuTitle, action: #selector(inspectSelected(_:)), keyEquivalent: "")
        item.target = self
        if let sym = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil) {
            item.image = sym
        }
        menu.addItem(item)
        return menu
    }

    @objc private func inspectSelected(_ sender: AnyObject?) {
        let urls = selectedSupportedURLs()
        guard !urls.isEmpty else { return }
        var comps = URLComponents()
        comps.scheme = "minfo"
        comps.host = "open"
        comps.queryItems = urls.map { URLQueryItem(name: "p", value: $0.path) }
        guard let targetURL = comps.url else { return }
        NSWorkspace.shared.open(targetURL)
    }

    private func selectedSupportedURLs() -> [URL] {
        guard let selected = FIFinderSyncController.default().selectedItemURLs() else { return [] }
        return selected.filter { Self.supportedExtensions.contains($0.pathExtension.lowercased()) }
    }

    private static var menuTitle: String {
        for code in Locale.preferredLanguages {
            switch code.prefix(2).lowercased() {
            case "fr": return "Inspecter avec mINFO"
            case "es": return "Inspeccionar con mINFO"
            case "it": return "Ispeziona con mINFO"
            case "en": return "Inspect with mINFO"
            default: continue
            }
        }
        return "Inspect with mINFO"
    }
}
