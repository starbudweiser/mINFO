import AppKit
import SwiftUI
import mINFOCore

@MainActor
func centerOnCursorScreen(_ window: NSWindow) {
    let mouse = NSEvent.mouseLocation
    let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main ?? NSScreen.screens.first
    guard let vf = screen?.visibleFrame else { return }
    let size = window.frame.size
    let x = vf.origin.x + (vf.width - size.width) / 2
    let y = vf.origin.y + (vf.height - size.height) / 2
    window.setFrameOrigin(NSPoint(x: round(x), y: round(y)))
}

@MainActor
func centerOnMainWindow(_ child: NSWindow) {
    if let host = AppDelegate.shared?.mainWindow, host.isVisible {
        let hf = host.frame
        let cf = child.frame
        let x = hf.origin.x + (hf.width - cf.width) / 2
        let y = hf.origin.y + (hf.height - cf.height) / 2
        child.setFrameOrigin(NSPoint(x: round(x), y: round(y)))
    } else {
        centerOnCursorScreen(child)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSToolbarDelegate {
    static weak var shared: AppDelegate?
    var mainWindow: NSWindow?
    private var silentLaunch = false
    private var captureDir: String?
    private var cliFiles: [URL] = []

    func applicationWillFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        parseCLI()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        AppState.shared.applyAppearance()
        buildMenus()
        createMainWindow()

        if !cliFiles.isEmpty {
            AppState.shared.openURLs(cliFiles)
        }

        if let dir = captureDir {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 900_000_000)
                captureWindow(to: dir)
                NSApp.terminate(nil)
            }
        } else {
            Updater.shared.tick(busy: false)
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        var fileURLs: [URL] = []
        for url in urls {
            if url.scheme == "minfo",
               let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
               let items = comps.queryItems {
                for item in items where item.name == "p" {
                    if let path = item.value, !path.isEmpty {
                        fileURLs.append(URL(fileURLWithPath: path))
                    }
                }
            } else if url.isFileURL {
                fileURLs.append(url)
            }
        }
        guard !fileURLs.isEmpty else { return }
        AppState.shared.openURLs(fileURLs)
        if !silentLaunch {
            mainWindow?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            mainWindow?.makeKeyAndOrderFront(nil)
        }
        return true
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        AppState.shared.refreshFinderExtensionStatus()
    }

    private func parseCLI() {
        let args = CommandLine.arguments
        var i = 1
        while i < args.count {
            let arg = args[i]
            if arg == "--silent" {
                silentLaunch = true
            } else if arg == "--capture", i + 1 < args.count {
                captureDir = args[i + 1]
                silentLaunch = true
                i += 1
            } else if arg == "--theme", i + 1 < args.count {
                if let pref = AppThemePreference(rawValue: args[i + 1]) {
                    AppState.shared.themePreference = pref
                }
                i += 1
            } else if arg == "--open", i + 1 < args.count {
                cliFiles.append(URL(fileURLWithPath: args[i + 1]))
                i += 1
            } else if !arg.hasPrefix("-"), FileManager.default.fileExists(atPath: arg) {
                cliFiles.append(URL(fileURLWithPath: arg))
            }
            i += 1
        }
    }

    private func createMainWindow() {
        let contentView = MainView(state: AppState.shared)
        let host = NSHostingController(rootView: contentView)
        let w = NSWindow(contentViewController: host)
        w.title = "mINFO"
        w.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.backgroundColor = Theme.bgNS
        w.minSize = NSSize(width: 900, height: 580)
        w.setContentSize(NSSize(width: 1140, height: 700))

        // Barre d'outils unifiée vide pour aligner les boutons de fenêtre sur la rangée de 36 px
        let tb = NSToolbar(identifier: "mINFOToolbar")
        tb.delegate = self
        tb.showsBaselineSeparator = false
        w.toolbar = tb
        w.toolbarStyle = .unifiedCompact

        centerOnCursorScreen(w)
        if silentLaunch {
            w.orderBack(nil)
        } else {
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
        self.mainWindow = w
    }

    private func buildMenus() {
        let mainMenu = NSMenu()

        // Menu application (nom en texte normal, sans couleur, règle Socle)
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "mINFO")
        appMenu.addItem(withTitle: L.t("menu.about"), action: #selector(openAbout), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L.t("menu.settings"), action: #selector(openSettings), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L.t("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        // Menu Fichier
        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: L.t("menu.file"))
        fileMenu.addItem(withTitle: L.t("menu.open"), action: #selector(openFiles), keyEquivalent: "o")
        fileMenu.addItem(withTitle: L.t("menu.export"), action: #selector(exportCurrent), keyEquivalent: "e")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: L.t("btn.copy_summary"), action: #selector(copySummary), keyEquivalent: "c")
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        NSApp.mainMenu = mainMenu
    }

    @objc private func openAbout() { AboutWindowController.shared.show() }
    @objc private func openSettings() { SettingsWindowController.shared.show() }
    @objc private func openFiles() { AppState.shared.presentOpenPanel() }
    @objc private func exportCurrent() {
        if AppState.shared.selectedFile != nil { AppState.shared.showExportSheet = true }
    }
    @objc private func copySummary() { AppState.shared.copySummary() }

    private func captureWindow(to dir: String) {
        guard let w = mainWindow, let root = w.contentView?.superview else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let themes: [(AppThemePreference, String)] = [(.dark, "dark"), (.light, "light")]
        for (pref, suffix) in themes {
            AppState.shared.themePreference = pref
            w.appearance = pref.nsAppearance
            root.layoutSubtreeIfNeeded()
            root.displayIfNeeded()
            let bounds = root.bounds
            guard let rep = root.bitmapImageRepForCachingDisplay(in: bounds) else { continue }
            root.cacheDisplay(in: bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                let out = (dir as NSString).appendingPathComponent("minfo_\(suffix).png")
                try? png.write(to: URL(fileURLWithPath: out))
            }
        }
    }
}

@main
enum mINFOEntry {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
