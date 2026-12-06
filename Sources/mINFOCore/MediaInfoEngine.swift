import Foundation
import Darwin

/// Pont dynamique vers libmediainfo.0.dylib embarquée (Contents/Frameworks) ou Homebrew.
public final class MediaInfoLibrary: @unchecked Sendable {
    public static let shared = MediaInfoLibrary()

    public enum StreamType: UInt32 {
        case general = 0
        case video = 1
        case audio = 2
        case text = 3
        case other = 4
        case image = 5
        case menu = 6
    }

    public enum InfoType: UInt32 {
        case name = 0
        case text = 1
        case measure = 2
        case options = 3
        case nameText = 4
        case measureText = 5
        case info = 6
        case howTo = 7
    }

    private typealias FnNew = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias FnDelete = @convention(c) (UnsafeMutableRawPointer?) -> Void
    private typealias FnOpen = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> Int
    private typealias FnClose = @convention(c) (UnsafeMutableRawPointer?) -> Void
    private typealias FnOption = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> UnsafePointer<CChar>?
    private typealias FnInform = @convention(c) (UnsafeMutableRawPointer?, Int) -> UnsafePointer<CChar>?
    private typealias FnGet = @convention(c) (UnsafeMutableRawPointer?, UInt32, Int, UnsafePointer<CChar>?, UInt32, UInt32) -> UnsafePointer<CChar>?
    private typealias FnCountGet = @convention(c) (UnsafeMutableRawPointer?, UInt32, Int) -> Int

    private var handle: UnsafeMutableRawPointer?
    private var fnNew: FnNew?
    private var fnDelete: FnDelete?
    private var fnOpen: FnOpen?
    private var fnClose: FnClose?
    private var fnOption: FnOption?
    private var fnInform: FnInform?
    private var fnGet: FnGet?
    private var fnCountGet: FnCountGet?

    public private(set) var isAvailable: Bool = false

    private init() {
        var candidates: [String] = []
        if let fw = Bundle.main.privateFrameworksPath {
            candidates.append((fw as NSString).appendingPathComponent("libmediainfo.0.dylib"))
            candidates.append((fw as NSString).appendingPathComponent("libmediainfo.dylib"))
        }
        candidates.append(contentsOf: [
            "/opt/homebrew/opt/libmediainfo/lib/libmediainfo.0.dylib",
            "/opt/homebrew/lib/libmediainfo.0.dylib",
            "/usr/local/lib/libmediainfo.0.dylib"
        ])

        for path in candidates where FileManager.default.fileExists(atPath: path) {
            if let lib = dlopen(path, RTLD_NOW | RTLD_LOCAL) {
                self.handle = lib
                self.fnNew = loadSym(lib, "MediaInfoA_New")
                self.fnDelete = loadSym(lib, "MediaInfoA_Delete")
                self.fnOpen = loadSym(lib, "MediaInfoA_Open")
                self.fnClose = loadSym(lib, "MediaInfoA_Close")
                self.fnOption = loadSym(lib, "MediaInfoA_Option")
                self.fnInform = loadSym(lib, "MediaInfoA_Inform")
                self.fnGet = loadSym(lib, "MediaInfoA_Get")
                self.fnCountGet = loadSym(lib, "MediaInfoA_Count_Get")
                if fnNew != nil, fnDelete != nil, fnOpen != nil, fnClose != nil,
                   fnOption != nil, fnInform != nil, fnGet != nil, fnCountGet != nil {
                    self.isAvailable = true
                    break
                }
            }
        }
    }

    private func loadSym<T>(_ lib: UnsafeMutableRawPointer, _ name: String) -> T? {
        guard let sym = dlsym(lib, name) else { return nil }
        return unsafeBitCast(sym, to: T.self)
    }

    public final class Session {
        private let lib: MediaInfoLibrary
        private let mi: UnsafeMutableRawPointer

        init?(lib: MediaInfoLibrary, path: String) {
            guard lib.isAvailable, let mi = lib.fnNew?() else { return nil }
            self.lib = lib
            self.mi = mi
            _ = lib.fnOption?(mi, "CharSet", "UTF-8")
            let opened = path.withCString { lib.fnOpen?(mi, $0) ?? 0 }
            guard opened != 0 else {
                lib.fnDelete?(mi)
                return nil
            }
        }

        deinit {
            lib.fnClose?(mi)
            lib.fnDelete?(mi)
        }

        public func count(_ stream: StreamType) -> Int {
            lib.fnCountGet?(mi, stream.rawValue, -1) ?? 0
        }

        public func get(_ stream: StreamType, _ index: Int, _ parameter: String, info: InfoType = .text) -> String {
            let ptr = parameter.withCString {
                lib.fnGet?(mi, stream.rawValue, index, $0, info.rawValue, InfoType.name.rawValue)
            }
            guard let ptr else { return "" }
            return String(cString: ptr).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        public func inform(format: String = "") -> String {
            _ = format.withCString { lib.fnOption?(mi, "Inform", $0) }
            guard let ptr = lib.fnInform?(mi, 0) else { return "" }
            return String(cString: ptr)
        }
    }

    public func open(path: String) -> Session? {
        Session(lib: self, path: path)
    }
}
