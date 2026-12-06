import Foundation
import ImageIO

public struct AnalyzerOptions: Sendable {
    public var useBinaryUnits: Bool
    public var flagVFR: Bool

    public init(useBinaryUnits: Bool = false, flagVFR: Bool = true) {
        self.useBinaryUnits = useBinaryUnits
        self.flagVFR = flagVFR
    }
}

public enum MediaAnalyzer {
    public static func analyze(url: URL, options: AnalyzerOptions = AnalyzerOptions()) async -> MediaFile {
        await Task.detached(priority: .userInitiated) {
            analyzeSync(url: url, options: options)
        }.value
    }

    public static func analyzeSync(url: URL, options: AnalyzerOptions = AnalyzerOptions()) -> MediaFile {
        let stdURL = url.standardizedFileURL
        let fileName = stdURL.lastPathComponent
        let ext = stdURL.pathExtension.uppercased()
        let category = SupportedMediaExtensions.category(for: stdURL)
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: stdURL.path)[.size] as? NSNumber)?.int64Value ?? 0
        let formattedSize = formatBytes(fileSize, binary: options.useBinaryUnits)

        if category == .image {
            return analyzeImage(url: stdURL, fileName: fileName, ext: ext, fileSize: fileSize, formattedSize: formattedSize, options: options)
        }

        if let session = MediaInfoLibrary.shared.open(path: stdURL.path) {
            return buildFromMediaInfo(session: session, url: stdURL, fileName: fileName, ext: ext, category: category, fileSize: fileSize, formattedSize: formattedSize, options: options)
        }

        // Repli si libmediainfo indisponible ou fichier illisible
        let alert = MediaAlert(id: "err", kind: .warning, message: L.t("alert.read_error"))
        let general = MediaStreamCard(
            id: "general",
            kind: .general,
            title: L.t("stream.general"),
            subtitle: L.t("stream.container"),
            badgeLetter: "G",
            properties: [
                MediaProperty(label: L.t("prop.format"), value: ext.isEmpty ? "—" : ext),
                MediaProperty(label: L.t("prop.size"), value: formattedSize)
            ]
        )
        let snap = MediaSnapshot(
            container: ext, fileSizeBytes: fileSize, durationSeconds: nil,
            videoCodec: nil, resolution: nil, frameRate: nil, isVFR: false,
            chromaBitDepth: nil, colorSpace: nil, hdrFormat: nil,
            audioCodec: nil, audioSpec: nil, overallBitrate: nil,
            videoCount: 0, audioCount: 0, subtitleCount: 0
        )
        return MediaFile(
            url: stdURL, fileName: fileName, fileExtension: ext.isEmpty ? "FILE" : ext,
            category: category, sidebarSubtitle: formattedSize,
            sidebarBadge: nil, sidebarBadgeIsWarning: false,
            statusAlert: alert, chips: [SpecChip(label: L.t("chip.size"), value: formattedSize)],
            cards: [general], rawText: "\(fileName)\n\(formattedSize)", rawJSON: "{}",
            snapshot: snap, footerSummary: ""
        )
    }

    private static func buildFromMediaInfo(
        session: MediaInfoLibrary.Session,
        url: URL,
        fileName: String,
        ext: String,
        category: MediaCategory,
        fileSize: Int64,
        formattedSize: String,
        options: AnalyzerOptions
    ) -> MediaFile {
        let vCount = session.count(.video)
        let aCount = session.count(.audio)
        let tCount = session.count(.text)
        let mCount = session.count(.menu)

        let genFormat = nonEmpty(session.get(.general, 0, "Format"), fallback: ext)
        let durMs = Double(session.get(.general, 0, "Duration")) ?? 0
        let durSec = durMs > 0 ? durMs / 1000.0 : nil
        let durShort = durSec.map { formatDurationShort($0) }
        let durLong = nonEmpty(session.get(.general, 0, "Duration/String3"), fallback: durShort ?? "")
        let overallBitrate = formatBitrate(session.get(.general, 0, "OverallBitRate"))
        let writingApp = session.get(.general, 0, "Encoded_Application")
        let encodedDate = session.get(.general, 0, "Encoded_Date")

        var cards: [MediaStreamCard] = []
        var chips: [SpecChip] = []
        chips.append(SpecChip(label: L.t("chip.container"), value: genFormat))

        var snapVideoCodec: String?
        var snapResolution: String?
        var snapFps: String?
        var snapIsVFR = false
        var snapChromaBit: String?
        var snapColorSpace: String?
        var snapHDR: String?
        var snapAudioCodec: String?
        var snapAudioSpec: String?

        // Vidéo
        for i in 0..<vCount {
            let format = session.get(.video, i, "Format")
            let commercial = session.get(.video, i, "Format_Commercial_IfAny")
            let codecID = session.get(.video, i, "CodecID")
            let baseCodec = nonEmpty(commercial, fallback: format)
            let codecDisplay = codecID.isEmpty ? baseCodec : "\(baseCodec) (\(codecID))"
            let w = session.get(.video, i, "Width")
            let h = session.get(.video, i, "Height")
            let dar = session.get(.video, i, "DisplayAspectRatio/String")
            let resSimple = (!w.isEmpty && !h.isEmpty) ? "\(w) × \(h)" : ""
            let resFull = resSimple.isEmpty ? "" : (dar.isEmpty ? resSimple : "\(resSimple) (\(resolutionTag(w: Int(w) ?? 0, h: Int(h) ?? 0))\(dar))")

            let fps = session.get(.video, i, "FrameRate")
            let fpsMode = session.get(.video, i, "FrameRate_Mode")
            let isVFR = fpsMode.uppercased() == "VFR"
            let fpsMin = session.get(.video, i, "FrameRate_Minimum")
            let fpsMax = session.get(.video, i, "FrameRate_Maximum")
            let fpsDisplay: String
            if isVFR && !fpsMin.isEmpty && !fpsMax.isEmpty {
                fpsDisplay = "\(L.t("prop.variable")) (\(fpsMin) → \(fpsMax) ips)"
            } else if !fps.isEmpty {
                let modeLabel = isVFR ? L.t("prop.variable") : L.t("prop.constant")
                fpsDisplay = "\(fps) ips (\(modeLabel))"
            } else {
                fpsDisplay = ""
            }

            let bitrate = formatBitrate(session.get(.video, i, "BitRate"))
            let chroma = session.get(.video, i, "ChromaSubsampling")
            let bitDepth = session.get(.video, i, "BitDepth")
            let chromaBit = [chroma, bitDepth.isEmpty ? "" : "\(bitDepth) bits"].filter { !$0.isEmpty }.joined(separator: " · ")

            let primaries = session.get(.video, i, "colour_primaries")
            let transfer = session.get(.video, i, "transfer_characteristics")
            let matrix = session.get(.video, i, "matrix_coefficients")
            let range = session.get(.video, i, "colour_range")
            let hdr = session.get(.video, i, "HDR_Format")
            let colorMain = [primaries, range].filter { !$0.isEmpty }.joined(separator: " · ")

            let profile = session.get(.video, i, "Format_Profile")
            let scan = session.get(.video, i, "ScanType")

            if i == 0 {
                snapVideoCodec = baseCodec
                snapResolution = resSimple.isEmpty ? nil : resSimple
                snapFps = fps.isEmpty ? nil : (isVFR ? "\(fps) ips (VFR)" : "\(fps) ips")
                snapIsVFR = isVFR
                snapChromaBit = chromaBit.isEmpty ? nil : chromaBit
                snapColorSpace = primaries.isEmpty ? nil : primaries
                snapHDR = hdr.isEmpty ? nil : hdr

                if !resSimple.isEmpty { chips.append(SpecChip(label: L.t("chip.resolution"), value: resSimple)) }
                if !fps.isEmpty { chips.append(SpecChip(label: L.t("chip.fps"), value: isVFR ? "\(fps) ips (VFR)" : "\(fps) ips")) }
                let colorChip = [chromaBit, primaries].filter { !$0.isEmpty }.joined(separator: " · ")
                if !colorChip.isEmpty { chips.append(SpecChip(label: L.t("chip.color"), value: colorChip)) }
            }

            var props: [MediaProperty] = []
            if !codecDisplay.isEmpty { props.append(MediaProperty(label: L.t("prop.codec"), value: codecDisplay, isHighlighted: true)) }
            if !resFull.isEmpty { props.append(MediaProperty(label: L.t("prop.resolution"), value: resFull)) }
            if !fpsDisplay.isEmpty { props.append(MediaProperty(label: L.t("prop.fps"), value: fpsDisplay, isWarning: isVFR && options.flagVFR)) }
            if !bitrate.isEmpty { props.append(MediaProperty(label: L.t("prop.bitrate"), value: bitrate)) }
            if !chromaBit.isEmpty { props.append(MediaProperty(label: L.t("prop.chroma"), value: chromaBit)) }
            if !hdr.isEmpty { props.append(MediaProperty(label: L.t("prop.hdr"), value: hdr, isHighlighted: true)) }
            if !colorMain.isEmpty { props.append(MediaProperty(label: L.t("prop.colorspace"), value: colorMain)) }

            if !profile.isEmpty { props.append(MediaProperty(label: L.t("prop.profile"), value: profile, isExtended: true)) }
            let matTrans = [matrix, transfer].filter { !$0.isEmpty }.joined(separator: " / ")
            if !matTrans.isEmpty { props.append(MediaProperty(label: "Matrice / Transfert", value: matTrans, isExtended: true)) }
            if !scan.isEmpty { props.append(MediaProperty(label: L.t("prop.scan"), value: scan, isExtended: true)) }

            cards.append(MediaStreamCard(
                id: "video-\(i)",
                kind: .video,
                title: L.t("stream.video"),
                subtitle: "\(L.f("stream.track", i + 1)) · \(format)",
                badgeLetter: "V",
                properties: props
            ))
        }

        // Audio
        for i in 0..<aCount {
            let format = session.get(.audio, i, "Format")
            let commercial = session.get(.audio, i, "Format_Commercial_IfAny")
            let codecDisplay = nonEmpty(commercial, fallback: format)
            let ch = session.get(.audio, i, "Channel(s)")
            let chLayout = session.get(.audio, i, "ChannelLayout")
            let chDisplay = ch.isEmpty ? "" : (chLayout.isEmpty ? "\(ch) ch" : "\(ch) (\(chLayout))")
            let sr = formatSampleRate(session.get(.audio, i, "SamplingRate"))
            let bd = session.get(.audio, i, "BitDepth")
            let srDisplay = [sr, bd.isEmpty ? "" : "\(bd) bits"].filter { !$0.isEmpty }.joined(separator: " · ")
            let bitrate = formatBitrate(session.get(.audio, i, "BitRate"))
            let lang = session.get(.audio, i, "Language/String")
            let streamSize = formatBytes(Int64(session.get(.audio, i, "StreamSize")) ?? 0, binary: options.useBinaryUnits)

            if i == 0 {
                snapAudioCodec = codecDisplay
                snapAudioSpec = [srDisplay, chDisplay].filter { !$0.isEmpty }.joined(separator: " · ")
                if vCount == 0 {
                    if !codecDisplay.isEmpty { chips.append(SpecChip(label: L.t("chip.codec"), value: codecDisplay)) }
                    if !srDisplay.isEmpty { chips.append(SpecChip(label: L.t("chip.sample_rate"), value: srDisplay)) }
                    if !chDisplay.isEmpty { chips.append(SpecChip(label: L.t("chip.channels"), value: chDisplay)) }
                }
            }

            var props: [MediaProperty] = []
            if !codecDisplay.isEmpty { props.append(MediaProperty(label: L.t("prop.codec"), value: codecDisplay, isHighlighted: true)) }
            if !chDisplay.isEmpty { props.append(MediaProperty(label: L.t("prop.channels"), value: chDisplay)) }
            if !srDisplay.isEmpty { props.append(MediaProperty(label: L.t("prop.sampling"), value: srDisplay)) }
            if !bitrate.isEmpty { props.append(MediaProperty(label: L.t("prop.bitrate"), value: bitrate)) }
            if !lang.isEmpty { props.append(MediaProperty(label: L.t("prop.language"), value: lang)) }
            if (Int64(session.get(.audio, i, "StreamSize")) ?? 0) > 0 {
                props.append(MediaProperty(label: L.t("prop.stream_size"), value: streamSize, isExtended: true))
            }

            let subTitle = lang.isEmpty ? "\(L.f("stream.track", i + 1)) · \(format)" : "\(L.f("stream.track", i + 1)) · \(lang)"
            cards.append(MediaStreamCard(
                id: "audio-\(i)",
                kind: .audio,
                title: L.t("stream.audio"),
                subtitle: subTitle,
                badgeLetter: "A",
                properties: props
            ))
        }

        if let durShort { chips.append(SpecChip(label: L.t("chip.duration"), value: durShort)) }
        chips.append(SpecChip(label: L.t("chip.size"), value: formattedSize))

        // Général
        var genProps: [MediaProperty] = [
            MediaProperty(label: L.t("prop.format"), value: "\(genFormat) (.\(ext))"),
            MediaProperty(label: L.t("prop.size"), value: "\(formattedSize) (\(NumberFormatter.localizedString(from: NSNumber(value: fileSize), number: .decimal)) o)")
        ]
        if !durLong.isEmpty { genProps.append(MediaProperty(label: L.t("prop.duration"), value: durLong)) }
        if !overallBitrate.isEmpty { genProps.append(MediaProperty(label: L.t("prop.overall_bitrate"), value: overallBitrate)) }
        if !writingApp.isEmpty { genProps.append(MediaProperty(label: L.t("prop.writing_app"), value: writingApp)) }
        if !encodedDate.isEmpty { genProps.append(MediaProperty(label: L.t("prop.encoded_date"), value: encodedDate, isExtended: true)) }

        cards.append(MediaStreamCard(
            id: "general",
            kind: .general,
            title: L.t("stream.general"),
            subtitle: L.t("stream.container"),
            badgeLetter: "G",
            properties: genProps
        ))

        // Sous-titres & Timecode / Chapitres
        let tc = session.get(.other, 0, "TimeCode_FirstFrame")
        if tCount > 0 || mCount > 0 || !tc.isEmpty {
            var subProps: [MediaProperty] = []
            for i in 0..<tCount {
                let sLang = nonEmpty(session.get(.text, i, "Language/String"), fallback: "—")
                let sFmt = session.get(.text, i, "Format")
                let def = session.get(.text, i, "Default") == "Yes" ? " (défaut)" : ""
                subProps.append(MediaProperty(label: L.f("prop.subtitle_n", i + 1), value: "\(sLang) · \(sFmt)\(def)"))
            }
            if mCount > 0 {
                let chCount = session.get(.menu, 0, "Chapters_Pos_End")
                subProps.append(MediaProperty(label: L.t("prop.chapters"), value: chCount.isEmpty ? L.t("prop.yes") : "\(chCount)"))
            }
            if !tc.isEmpty {
                subProps.append(MediaProperty(label: L.t("prop.timecode"), value: tc))
            }
            cards.append(MediaStreamCard(
                id: "subtitles",
                kind: .subtitle,
                title: L.t("stream.subtitles"),
                subtitle: tCount > 0 ? L.f("foot.sub_n", tCount) : L.t("prop.timecode"),
                badgeLetter: "T",
                properties: subProps
            ))
        }

        // Statut & badges
        let alert: MediaAlert
        var badge: String? = nil
        var badgeWarn = false
        if snapIsVFR && options.flagVFR {
            alert = MediaAlert(id: "vfr", kind: .warning, message: "⚠ \(L.t("alert.vfr"))")
            badge = "VFR"
            badgeWarn = true
        } else if let hdr = snapHDR {
            alert = MediaAlert(id: "hdr", kind: .ok, message: "✓ \(L.f("alert.hdr_detected", hdr))")
            badge = "HDR"
        } else if vCount > 0 {
            alert = MediaAlert(id: "cfr", kind: .ok, message: "✓ \(L.t("alert.cfr_ready"))")
        } else if aCount > 0 {
            let lossless = ["PCM", "FLAC", "ALAC", "WAV", "AIFF"].contains(where: { (snapAudioCodec ?? "").uppercased().contains($0) })
            alert = MediaAlert(id: "aud", kind: .ok, message: "✓ \(lossless ? L.t("alert.audio_lossless") : L.t("alert.audio_ok"))")
        } else {
            alert = MediaAlert(id: "ok", kind: .ok, message: "✓ \(genFormat)")
        }

        // Sous-titre de la ligne latérale
        let sideParts: [String]
        if vCount > 0 {
            let resShort = shortResLabel(snapResolution)
            sideParts = [resShort, snapVideoCodec ?? "", formattedSize].filter { !$0.isEmpty }
        } else {
            sideParts = [snapAudioCodec ?? genFormat, snapAudioSpec ?? "", formattedSize].filter { !$0.isEmpty }
        }

        let rawText = session.inform(format: "")
        let rawJSON = session.inform(format: "JSON")

        let footerParts = [
            vCount > 0 ? L.f("foot.video_n", vCount) : nil,
            aCount > 0 ? L.f("foot.audio_n", aCount) : nil,
            tCount > 0 ? L.f("foot.sub_n", tCount) : nil
        ].compactMap { $0 }.joined(separator: " · ")

        let snap = MediaSnapshot(
            container: "\(genFormat) (.\(ext))",
            fileSizeBytes: fileSize,
            durationSeconds: durSec,
            videoCodec: snapVideoCodec,
            resolution: snapResolution,
            frameRate: snapFps,
            isVFR: snapIsVFR,
            chromaBitDepth: snapChromaBit,
            colorSpace: snapHDR != nil ? "\(snapColorSpace ?? "") · \(snapHDR!)" : snapColorSpace,
            hdrFormat: snapHDR,
            audioCodec: snapAudioCodec,
            audioSpec: snapAudioSpec,
            overallBitrate: overallBitrate.isEmpty ? nil : overallBitrate,
            videoCount: vCount,
            audioCount: aCount,
            subtitleCount: tCount
        )

        return MediaFile(
            url: url,
            fileName: fileName,
            fileExtension: ext.isEmpty ? "FILE" : ext,
            category: vCount > 0 ? .video : (aCount > 0 ? .audio : category),
            sidebarSubtitle: sideParts.joined(separator: " · "),
            sidebarBadge: badge,
            sidebarBadgeIsWarning: badgeWarn,
            statusAlert: alert,
            chips: chips,
            cards: cards,
            rawText: rawText,
            rawJSON: rawJSON,
            snapshot: snap,
            footerSummary: footerParts
        )
    }

    private static func analyzeImage(
        url: URL,
        fileName: String,
        ext: String,
        fileSize: Int64,
        formattedSize: String,
        options: AnalyzerOptions
    ) -> MediaFile {
        var props: [MediaProperty] = []
        var chips: [SpecChip] = [SpecChip(label: L.t("chip.format"), value: ext)]
        var resText: String?
        var colorText: String?
        var rawLines: [String] = ["Image", "Nom complet : \(url.path)", "Format : \(ext)", "Taille : \(formattedSize)"]

        if let src = CGImageSourceCreateWithURL(url as CFURL, nil),
           let dict = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
            let w = dict[kCGImagePropertyPixelWidth] as? Int ?? 0
            let h = dict[kCGImagePropertyPixelHeight] as? Int ?? 0
            if w > 0 && h > 0 {
                resText = "\(w) × \(h)"
                chips.append(SpecChip(label: L.t("chip.resolution"), value: resText!))
                props.append(MediaProperty(label: L.t("prop.resolution"), value: "\(w) × \(h) px", isHighlighted: true))
                rawLines.append("Définition : \(w) × \(h) px")
            }
            if let depth = dict[kCGImagePropertyDepth] as? Int {
                let model = dict[kCGImagePropertyColorModel] as? String ?? "RGB"
                colorText = "\(model) · \(depth) bits"
                chips.append(SpecChip(label: L.t("chip.color"), value: colorText!))
                props.append(MediaProperty(label: L.t("prop.colorspace"), value: colorText!))
                rawLines.append("Couleur : \(colorText!)")
            }
            if let profile = dict[kCGImagePropertyProfileName] as? String {
                props.append(MediaProperty(label: L.t("prop.color_profile"), value: profile))
                rawLines.append("Profil : \(profile)")
            }
            if let hasAlpha = dict[kCGImagePropertyHasAlpha] as? Bool {
                props.append(MediaProperty(label: L.t("prop.alpha"), value: hasAlpha ? L.t("prop.yes") : L.t("prop.no")))
            }
            if let dpiW = dict[kCGImagePropertyDPIWidth] as? Double {
                props.append(MediaProperty(label: L.t("prop.dpi"), value: "\(Int(dpiW.rounded())) DPI", isExtended: true))
            }
            if let tiff = dict[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
                let make = tiff[kCGImagePropertyTIFFMake] as? String ?? ""
                let model = tiff[kCGImagePropertyTIFFModel] as? String ?? ""
                let cam = [make, model].filter { !$0.isEmpty }.joined(separator: " ")
                if !cam.isEmpty {
                    props.append(MediaProperty(label: L.t("prop.camera"), value: cam, isExtended: true))
                    rawLines.append("Appareil : \(cam)")
                }
            }
        }
        chips.append(SpecChip(label: L.t("chip.size"), value: formattedSize))

        let imgCard = MediaStreamCard(
            id: "image-0", kind: .image, title: L.t("stream.image"),
            subtitle: ext, badgeLetter: "I", properties: props
        )
        let genCard = MediaStreamCard(
            id: "general", kind: .general, title: L.t("stream.general"),
            subtitle: L.t("stream.container"), badgeLetter: "G",
            properties: [
                MediaProperty(label: L.t("prop.format"), value: ext),
                MediaProperty(label: L.t("prop.size"), value: formattedSize)
            ]
        )
        let snap = MediaSnapshot(
            container: ext, fileSizeBytes: fileSize, durationSeconds: nil,
            videoCodec: ext, resolution: resText, frameRate: nil, isVFR: false,
            chromaBitDepth: nil, colorSpace: colorText, hdrFormat: nil,
            audioCodec: nil, audioSpec: nil, overallBitrate: nil,
            videoCount: 0, audioCount: 0, subtitleCount: 0
        )
        let sideSub = [resText ?? "", formattedSize].filter { !$0.isEmpty }.joined(separator: " · ")
        let jsonDict: [String: Any] = [
            "file": fileName, "format": ext, "sizeBytes": fileSize,
            "resolution": resText ?? "", "color": colorText ?? ""
        ]
        let jsonData = (try? JSONSerialization.data(withJSONObject: jsonDict, options: [.prettyPrinted, .sortedKeys])) ?? Data()
        let rawJSON = String(data: jsonData, encoding: .utf8) ?? "{}"

        return MediaFile(
            url: url, fileName: fileName, fileExtension: ext,
            category: .image, sidebarSubtitle: sideSub,
            sidebarBadge: nil, sidebarBadgeIsWarning: false,
            statusAlert: MediaAlert(id: "img", kind: .ok, message: "✓ \(L.t("alert.image_ok"))"),
            chips: chips, cards: [imgCard, genCard],
            rawText: rawLines.joined(separator: "\n"), rawJSON: rawJSON,
            snapshot: snap, footerSummary: L.t("foot.image_n")
        )
    }

    // MARK: - Formatters

    public static func formatBytes(_ bytes: Int64, binary: Bool) -> String {
        let style: ByteCountFormatter.CountStyle = binary ? .binary : .file
        let fmt = ByteCountFormatter()
        fmt.countStyle = style
        fmt.allowedUnits = [.useBytes, .useKB, .useMB, .useGB, .useTB]
        return fmt.string(fromByteCount: bytes)
    }

    private static func formatDurationShort(_ sec: Double) -> String {
        let total = Int(sec.rounded())
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0 ? String(format: "%02d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }

    private static func formatBitrate(_ raw: String) -> String {
        guard let bps = Double(raw), bps > 0 else { return "" }
        if bps >= 1_000_000 {
            return String(format: "%.1f Mb/s", bps / 1_000_000)
        } else if bps >= 1_000 {
            return String(format: "%.0f kb/s", bps / 1_000)
        }
        return "\(Int(bps)) b/s"
    }

    private static func formatSampleRate(_ raw: String) -> String {
        guard let hz = Double(raw), hz > 0 else { return "" }
        return String(format: "%.1f kHz", hz / 1_000)
    }

    private static func resolutionTag(w: Int, h: Int) -> String {
        if w >= 3840 || h >= 2160 { return "UHD 4K · " }
        if w >= 2560 || h >= 1440 { return "QHD · " }
        if w >= 1920 || h >= 1080 { return "Full HD · " }
        if w >= 1280 || h >= 720 { return "HD · " }
        return ""
    }

    private static func shortResLabel(_ res: String?) -> String {
        guard let res else { return "" }
        if res.contains("3840") || res.contains("4096") { return "4K" }
        if res.contains("1920") { return "1080p" }
        if res.contains("1280") { return "720p" }
        return res
    }

    private static func nonEmpty(_ s: String, fallback: String) -> String {
        s.isEmpty ? fallback : s
    }
}
