import Foundation

public enum MediaCategory: String, Codable, Sendable {
    case video
    case audio
    case image
    case other
}

public enum MediaAlertKind: String, Codable, Sendable {
    case ok
    case warning
    case info
}

public struct MediaAlert: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let kind: MediaAlertKind
    public let message: String

    public init(id: String, kind: MediaAlertKind, message: String) {
        self.id = id
        self.kind = kind
        self.message = message
    }
}

public struct MediaProperty: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let label: String
    public let value: String
    public let isHighlighted: Bool
    public let isWarning: Bool
    public let isExtended: Bool

    public init(
        id: String? = nil,
        label: String,
        value: String,
        isHighlighted: Bool = false,
        isWarning: Bool = false,
        isExtended: Bool = false
    ) {
        self.id = id ?? "\(label):\(value)"
        self.label = label
        self.value = value
        self.isHighlighted = isHighlighted
        self.isWarning = isWarning
        self.isExtended = isExtended
    }
}

public enum StreamKind: String, Codable, Sendable {
    case video
    case audio
    case general
    case subtitle
    case image
}

public struct MediaStreamCard: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let kind: StreamKind
    public let title: String
    public let subtitle: String
    public let badgeLetter: String
    public let properties: [MediaProperty]

    public init(
        id: String,
        kind: StreamKind,
        title: String,
        subtitle: String,
        badgeLetter: String,
        properties: [MediaProperty]
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.badgeLetter = badgeLetter
        self.properties = properties
    }
}

public struct SpecChip: Identifiable, Equatable, Codable, Sendable {
    public let id: String
    public let label: String
    public let value: String

    public init(label: String, value: String) {
        self.id = "\(label):\(value)"
        self.label = label
        self.value = value
    }
}

public struct MediaSnapshot: Equatable, Codable, Sendable {
    public let container: String
    public let fileSizeBytes: Int64
    public let durationSeconds: Double?
    public let videoCodec: String?
    public let resolution: String?
    public let frameRate: String?
    public let isVFR: Bool
    public let chromaBitDepth: String?
    public let colorSpace: String?
    public let hdrFormat: String?
    public let audioCodec: String?
    public let audioSpec: String?
    public let overallBitrate: String?
    public let videoCount: Int
    public let audioCount: Int
    public let subtitleCount: Int

    public init(
        container: String,
        fileSizeBytes: Int64,
        durationSeconds: Double?,
        videoCodec: String?,
        resolution: String?,
        frameRate: String?,
        isVFR: Bool,
        chromaBitDepth: String?,
        colorSpace: String?,
        hdrFormat: String?,
        audioCodec: String?,
        audioSpec: String?,
        overallBitrate: String?,
        videoCount: Int,
        audioCount: Int,
        subtitleCount: Int
    ) {
        self.container = container
        self.fileSizeBytes = fileSizeBytes
        self.durationSeconds = durationSeconds
        self.videoCodec = videoCodec
        self.resolution = resolution
        self.frameRate = frameRate
        self.isVFR = isVFR
        self.chromaBitDepth = chromaBitDepth
        self.colorSpace = colorSpace
        self.hdrFormat = hdrFormat
        self.audioCodec = audioCodec
        self.audioSpec = audioSpec
        self.overallBitrate = overallBitrate
        self.videoCount = videoCount
        self.audioCount = audioCount
        self.subtitleCount = subtitleCount
    }
}

public struct MediaFile: Identifiable, Equatable, Sendable {
    public let id: String
    public let url: URL
    public let fileName: String
    public let fileExtension: String
    public let category: MediaCategory
    public let sidebarSubtitle: String
    public let sidebarBadge: String?
    public let sidebarBadgeIsWarning: Bool
    public let statusAlert: MediaAlert
    public let chips: [SpecChip]
    public let cards: [MediaStreamCard]
    public let rawText: String
    public let rawJSON: String
    public let snapshot: MediaSnapshot
    public let footerSummary: String

    public init(
        url: URL,
        fileName: String,
        fileExtension: String,
        category: MediaCategory,
        sidebarSubtitle: String,
        sidebarBadge: String?,
        sidebarBadgeIsWarning: Bool,
        statusAlert: MediaAlert,
        chips: [SpecChip],
        cards: [MediaStreamCard],
        rawText: String,
        rawJSON: String,
        snapshot: MediaSnapshot,
        footerSummary: String
    ) {
        self.id = url.standardizedFileURL.path
        self.url = url
        self.fileName = fileName
        self.fileExtension = fileExtension
        self.category = category
        self.sidebarSubtitle = sidebarSubtitle
        self.sidebarBadge = sidebarBadge
        self.sidebarBadgeIsWarning = sidebarBadgeIsWarning
        self.statusAlert = statusAlert
        self.chips = chips
        self.cards = cards
        self.rawText = rawText
        self.rawJSON = rawJSON
        self.snapshot = snapshot
        self.footerSummary = footerSummary
    }
}

public enum SupportedMediaExtensions {
    public static let video: Set<String> = [
        "mov", "mp4", "m4v", "mkv", "webm", "mxf", "avi", "ts", "m2ts", "mts",
        "mpg", "mpeg", "wmv", "flv", "3gp", "ogv", "r3d", "braw", "dv", "vob"
    ]
    public static let audio: Set<String> = [
        "wav", "flac", "mp3", "aac", "m4a", "aiff", "aif", "ogg", "opus",
        "wma", "alac", "caf", "ac3", "eac3", "dts", "mka", "wv"
    ]
    public static let image: Set<String> = [
        "png", "jpg", "jpeg", "heic", "heif", "webp", "tiff", "tif", "exr",
        "dng", "cr2", "cr3", "nef", "arw", "raf", "gif", "bmp", "avif", "psd"
    ]
    public static let all: Set<String> = video.union(audio).union(image)

    public static func category(for url: URL) -> MediaCategory {
        let ext = url.pathExtension.lowercased()
        if video.contains(ext) { return .video }
        if audio.contains(ext) { return .audio }
        if image.contains(ext) { return .image }
        return .other
    }

    public static func isSupported(_ url: URL) -> Bool {
        all.contains(url.pathExtension.lowercased())
    }
}
