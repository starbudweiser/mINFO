import Foundation

public struct ComparisonRow: Identifiable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let valueA: String
    public let valueB: String
    public let isDifferent: Bool
    public let isBetterSize: Bool

    public init(label: String, valueA: String, valueB: String, isDifferent: Bool, isBetterSize: Bool = false) {
        self.id = label
        self.label = label
        self.valueA = valueA
        self.valueB = valueB
        self.isDifferent = isDifferent
        self.isBetterSize = isBetterSize
    }
}

public enum MediaDiff {
    public static func compare(_ a: MediaFile, _ b: MediaFile, binaryUnits: Bool = false) -> [ComparisonRow] {
        let sa = a.snapshot
        let sb = b.snapshot
        var rows: [ComparisonRow] = []

        func add(_ key: String, _ va: String?, _ vb: String?) {
            let lhs = va?.isEmpty == false ? va! : "—"
            let rhs = vb?.isEmpty == false ? vb! : "—"
            guard lhs != "—" || rhs != "—" else { return }
            rows.append(ComparisonRow(label: L.t(key), valueA: lhs, valueB: rhs, isDifferent: lhs != rhs))
        }

        add("chip.container", sa.container, sb.container)

        let sizeA = MediaAnalyzer.formatBytes(sa.fileSizeBytes, binary: binaryUnits)
        var sizeB = MediaAnalyzer.formatBytes(sb.fileSizeBytes, binary: binaryUnits)
        var better = false
        if sa.fileSizeBytes > 0 && sb.fileSizeBytes != sa.fileSizeBytes {
            let pct = Int(((Double(sb.fileSizeBytes - sa.fileSizeBytes) / Double(sa.fileSizeBytes)) * 100.0).rounded())
            let sign = pct > 0 ? "+" : ""
            sizeB += " (\(sign)\(pct) %)"
            better = pct < 0
        }
        rows.append(ComparisonRow(
            label: L.t("prop.size"),
            valueA: sizeA,
            valueB: sizeB,
            isDifferent: sa.fileSizeBytes != sb.fileSizeBytes,
            isBetterSize: better
        ))

        add("prop.codec", sa.videoCodec, sb.videoCodec)
        add("prop.resolution", sa.resolution, sb.resolution)
        add("prop.fps", sa.frameRate, sb.frameRate)
        add("prop.chroma", sa.chromaBitDepth, sb.chromaBitDepth)
        add("prop.colorspace", sa.colorSpace, sb.colorSpace)
        add("prop.overall_bitrate", sa.overallBitrate, sb.overallBitrate)
        add("stream.audio", sa.audioCodec, sb.audioCodec)
        add("prop.sampling", sa.audioSpec, sb.audioSpec)

        return rows
    }
}
