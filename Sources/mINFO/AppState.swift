import Foundation
import AppKit
import SwiftUI
import FinderSync
import mINFOCore

enum InspectorViewMode: String, CaseIterable, Identifiable {
    case essential, complete, raw
    var id: String { rawValue }
    var label: String {
        switch self {
        case .essential: return L.t("view.essential")
        case .complete: return L.t("view.complete")
        case .raw: return L.t("view.raw")
        }
    }
}

enum WorkspaceMode: String, CaseIterable {
    case inspector
    case compare
}

@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    @Published var files: [MediaFile] = []
    @Published var selectedFileID: String?
    @Published var compareTargetID: String?
    @Published var workspaceMode: WorkspaceMode = .inspector
    @Published var viewMode: InspectorViewMode {
        didSet { UserDefaults.standard.set(viewMode.rawValue, forKey: "defaultViewMode") }
    }
    @Published var filterText: String = ""
    @Published var showDifferencesOnly: Bool = false
    @Published var showExportSheet: Bool = false
    @Published var showSettings: Bool = false
    @Published var copiedToast: Bool = false
    @Published var isAnalyzing: Bool = false
    @Published var isFinderExtensionEnabled: Bool = false

    @Published var themePreference: AppThemePreference {
        didSet {
            UserDefaults.standard.set(themePreference.rawValue, forKey: "themePreference")
            applyAppearance()
        }
    }
    @Published var flagVFR: Bool {
        didSet {
            UserDefaults.standard.set(flagVFR, forKey: "flagVFR")
            Task { await reanalyzeAll() }
        }
    }
    @Published var useBinaryUnits: Bool {
        didSet {
            UserDefaults.standard.set(useBinaryUnits, forKey: "useBinaryUnits")
            Task { await reanalyzeAll() }
        }
    }

    @Published var legibleFont: Bool = UserDefaults.standard.bool(forKey: "legibleFont") {
        didSet { UserDefaults.standard.set(legibleFont, forKey: "legibleFont"); applyLook() }
    }
    @Published var textSize: Double = UserDefaults.standard.object(forKey: "textSize") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(textSize, forKey: "textSize"); applyLook() }
    }
    /// Taille de toute l'interface : le choix enregistré ; `shownZoom` est celle qui tient à l'écran.
    @Published var zoom: Double = UserDefaults.standard.object(forKey: "interfaceZoom") as? Double ?? 1 {
        didSet { UserDefaults.standard.set(zoom, forKey: "interfaceZoom") }
    }
    @Published var shownZoom: Double = 1
    var lookID: String { "\(legibleFont)-\(textSize)" }

    func applyLook() {
        Look.apply(legible: legibleFont, textScale: textSize)
        objectWillChange.send()
    }

    private init() {
        let savedTheme = UserDefaults.standard.string(forKey: "themePreference") ?? "dark"
        self.themePreference = AppThemePreference(rawValue: savedTheme) ?? .dark

        let savedView = UserDefaults.standard.string(forKey: "defaultViewMode") ?? "essential"
        self.viewMode = InspectorViewMode(rawValue: savedView) ?? .essential

        self.flagVFR = UserDefaults.standard.object(forKey: "flagVFR") as? Bool ?? true
        self.useBinaryUnits = UserDefaults.standard.object(forKey: "useBinaryUnits") as? Bool ?? false
        self.isFinderExtensionEnabled = Self.queryFinderExtensionEnabled()
        Look.apply(legible: legibleFont, textScale: textSize)
    }

    static func queryFinderExtensionEnabled() -> Bool {
        FIFinderSyncController.isExtensionEnabled
    }

    func refreshFinderExtensionStatus() {
        isFinderExtensionEnabled = Self.queryFinderExtensionEnabled()
    }

    func activateFinderExtension() {
        let appexURL = Bundle.main.bundleURL
            .appendingPathComponent("Contents/PlugIns/mINFOFinderSync.appex")
        let bundleID = (Bundle.main.bundleIdentifier ?? "fr.stephan.minfo") + ".findersync"

        Task.detached {
            if FileManager.default.fileExists(atPath: appexURL.path) {
                let add = Process()
                add.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
                add.arguments = ["-a", appexURL.path]
                try? add.run()
                add.waitUntilExit()

                let enable = Process()
                enable.executableURL = URL(fileURLWithPath: "/usr/bin/pluginkit")
                enable.arguments = ["-e", "use", "-i", bundleID]
                try? enable.run()
                enable.waitUntilExit()
            }
            await MainActor.run {
                self.refreshFinderExtensionStatus()
                if !self.isFinderExtensionEnabled {
                    FIFinderSyncController.showExtensionManagementInterface()
                }
            }
        }
    }

    func openFinderExtensionSettings() {
        FIFinderSyncController.showExtensionManagementInterface()
    }

    var analyzerOptions: AnalyzerOptions {
        AnalyzerOptions(useBinaryUnits: useBinaryUnits, flagVFR: flagVFR)
    }

    var filteredFiles: [MediaFile] {
        let q = filterText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return files }
        return files.filter {
            $0.fileName.lowercased().contains(q) || $0.sidebarSubtitle.lowercased().contains(q)
        }
    }

    var selectedFile: MediaFile? {
        if let id = selectedFileID, let f = files.first(where: { $0.id == id }) { return f }
        return files.first
    }

    var compareFileA: MediaFile? { selectedFile }

    var compareFileB: MediaFile? {
        guard files.count >= 2 else { return nil }
        if let id = compareTargetID, id != compareFileA?.id, let f = files.first(where: { $0.id == id }) {
            return f
        }
        return files.first(where: { $0.id != compareFileA?.id })
    }

    func applyAppearance() {
        NSApp?.appearance = themePreference.nsAppearance
    }

    func openURLs(_ urls: [URL]) {
        let expanded = expandURLs(urls)
        guard !expanded.isEmpty else { return }
        isAnalyzing = true
        let opts = analyzerOptions
        Task {
            var newlyAdded: [MediaFile] = []
            for url in expanded {
                let mf = await MediaAnalyzer.analyze(url: url, options: opts)
                newlyAdded.append(mf)
            }
            for mf in newlyAdded {
                if let idx = files.firstIndex(where: { $0.id == mf.id }) {
                    files[idx] = mf
                } else {
                    files.append(mf)
                }
            }
            if let first = newlyAdded.first {
                selectedFileID = first.id
            }
            if compareTargetID == nil, files.count >= 2 {
                compareTargetID = files.first(where: { $0.id != selectedFileID })?.id
            }
            isAnalyzing = false
        }
    }

    func reanalyzeAll() async {
        guard !files.isEmpty else { return }
        let urls = files.map(\.url)
        let opts = analyzerOptions
        var updated: [MediaFile] = []
        for url in urls {
            updated.append(await MediaAnalyzer.analyze(url: url, options: opts))
        }
        files = updated
    }

    func removeFile(_ file: MediaFile) {
        files.removeAll { $0.id == file.id }
        if selectedFileID == file.id {
            selectedFileID = files.first?.id
        }
        if compareTargetID == file.id {
            compareTargetID = files.first(where: { $0.id != selectedFileID })?.id
        }
        if files.count < 2 && workspaceMode == .compare {
            workspaceMode = .inspector
        }
    }

    func swapComparison() {
        guard let a = compareFileA, let b = compareFileB else { return }
        selectedFileID = b.id
        compareTargetID = a.id
    }

    func copySummary() {
        guard let f = selectedFile else { return }
        let text = MediaExporter.summary(for: f)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copiedToast = true
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            copiedToast = false
        }
    }

    func revealInFinder(_ file: MediaFile) {
        NSWorkspace.shared.activateFileViewerSelecting([file.url])
    }

    func presentOpenPanel() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        if panel.runModal() == .OK {
            openURLs(panel.urls)
        }
    }

    private func expandURLs(_ urls: [URL]) -> [URL] {
        var result: [URL] = []
        let fm = FileManager.default
        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                if let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) {
                    for case let child as URL in enumerator {
                        if SupportedMediaExtensions.isSupported(child) {
                            result.append(child)
                        }
                    }
                }
            } else {
                result.append(url)
            }
        }
        return result
    }
}
