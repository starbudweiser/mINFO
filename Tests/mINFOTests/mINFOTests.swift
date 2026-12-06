import XCTest
@testable import mINFOCore

final class mINFOTests: XCTestCase {
    func testAllLanguagesHaveCoreKeys() {
        let requiredKeys = [
            "view.essential", "view.complete", "view.raw",
            "btn.open_files", "btn.copy_summary", "btn.export",
            "about.title", "about.desc", "about.license", "about.warranty", "about.origin", "about.support",
            "upd.auto", "upd.check", "upd.uptodate", "upd.err.signature"
        ]
        for lang in AppLanguage.allCases {
            L.language = lang
            for key in requiredKeys {
                let value = L.t(key)
                XCTAssertNotEqual(value, key, "Missing translation for \(key) in \(lang.rawValue)")
                XCTAssertFalse(value.isEmpty)
            }
        }
        L.language = .fr
    }

    func testSupportedExtensions() {
        XCTAssertEqual(SupportedMediaExtensions.category(for: URL(fileURLWithPath: "/tmp/a.mov")), .video)
        XCTAssertEqual(SupportedMediaExtensions.category(for: URL(fileURLWithPath: "/tmp/a.wav")), .audio)
        XCTAssertEqual(SupportedMediaExtensions.category(for: URL(fileURLWithPath: "/tmp/a.png")), .image)
        XCTAssertTrue(SupportedMediaExtensions.isSupported(URL(fileURLWithPath: "/tmp/test.MKV")))
        XCTAssertFalse(SupportedMediaExtensions.isSupported(URL(fileURLWithPath: "/tmp/test.txt")))
    }

    func testImageAnalysisAndExport() {
        let iconURL = URL(fileURLWithPath: "/Volumes/OWC 6To/TAF/DEV/APPLICATIONS/mINFO/assets/AppIcon-1024.png")
        guard FileManager.default.fileExists(atPath: iconURL.path) else { return }
        let file = MediaAnalyzer.analyzeSync(url: iconURL)
        XCTAssertEqual(file.category, .image)
        XCTAssertEqual(file.snapshot.resolution, "1024 × 1024")
        XCTAssertTrue(MediaExporter.render(file, format: .summary).contains("1024"))
        XCTAssertTrue(MediaExporter.render(file, format: .markdown).contains("# AppIcon-1024.png"))
    }
}
