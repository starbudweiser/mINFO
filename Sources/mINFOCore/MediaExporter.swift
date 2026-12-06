import Foundation

public enum ExportFormat: String, CaseIterable, Identifiable, Sendable {
    case summary
    case text
    case json
    case markdown

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .summary: return L.t("exp.summary")
        case .text: return L.t("exp.txt")
        case .json: return L.t("exp.json")
        case .markdown: return L.t("exp.md")
        }
    }

    public var subtitle: String {
        switch self {
        case .summary: return L.t("exp.summary_sub")
        case .text: return L.t("exp.txt_sub")
        case .json: return L.t("exp.json_sub")
        case .markdown: return L.t("exp.md_sub")
        }
    }

    public var fileExtension: String {
        switch self {
        case .summary, .text: return "txt"
        case .json: return "json"
        case .markdown: return "md"
        }
    }
}

public enum MediaExporter {
    public static func render(_ file: MediaFile, format: ExportFormat) -> String {
        switch format {
        case .summary:
            return summary(for: file)
        case .text:
            return file.rawText
        case .json:
            return file.rawJSON
        case .markdown:
            return markdown(for: file)
        }
    }

    public static func summary(for file: MediaFile) -> String {
        let s = file.snapshot
        let headerChips = file.chips.map { "\($0.value)" }.joined(separator: " · ")
        var lines = ["\(file.fileName) — \(headerChips)"]
        if let vc = s.videoCodec {
            let parts = [vc, s.resolution, s.frameRate, s.chromaBitDepth, s.colorSpace].compactMap { $0 }.joined(separator: " · ")
            lines.append("\(L.t("stream.video")) : \(parts)")
        }
        if let ac = s.audioCodec {
            let parts = [ac, s.audioSpec].compactMap { $0 }.joined(separator: " · ")
            lines.append("\(L.t("stream.audio")) : \(parts)")
        }
        if s.subtitleCount > 0 {
            lines.append("\(L.t("stream.subtitles")) : \(L.f("foot.sub_n", s.subtitleCount))")
        }
        return lines.joined(separator: "\n")
    }

    public static func markdown(for file: MediaFile) -> String {
        var lines = ["# \(file.fileName)", "", "`\(file.url.path)`", ""]
        for card in file.cards {
            lines.append("## \(card.title) (\(card.subtitle))")
            lines.append("")
            lines.append("| \(L.t("cmp.property")) | Valeur |")
            lines.append("| --- | --- |")
            for prop in card.properties {
                lines.append("| \(prop.label) | \(prop.value) |")
            }
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    public static func comparisonTable(a: MediaFile, b: MediaFile, rows: [ComparisonRow]) -> String {
        var lines = [
            "| \(L.t("cmp.property")) | \(a.fileName) | \(b.fileName) |",
            "| --- | --- | --- |"
        ]
        for row in rows {
            lines.append("| \(row.label) | \(row.valueA) | \(row.valueB) |")
        }
        return lines.joined(separator: "\n")
    }
}
