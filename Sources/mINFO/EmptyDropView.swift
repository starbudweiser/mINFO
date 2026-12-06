import SwiftUI
import AppKit
import mINFOCore

struct EmptyDropView: View {
    @ObservedObject var state: AppState

    private let formatGroups: [(String, Color, Color)] = [
        ("MOV · MP4 · MXF", Theme.pastelVid, Theme.pastelVidInk),
        ("MKV · WebM · ProRes", Theme.pastelMkv, Theme.pastelMkvInk),
        ("WAV · FLAC · AAC · MP3", Theme.pastelAud, Theme.pastelAudInk),
        ("PNG · HEIC · EXR · TIFF", Theme.pastelGen, Theme.pastelGenInk)
    ]

    private let gridColumns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 14) {
                if let icon = NSApp.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 84, height: 84)
                }

                Theme.brandedTitle("mINFO", size: 22, weight: .bold)

                Text(L.t("empty.desc"))
                    .font(.system(size: 13))
                    .foregroundColor(Theme.textMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)

                VStack(spacing: 12) {
                    Button {
                        state.presentOpenPanel()
                    } label: {
                        Text(L.t("btn.open_files"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.onAccent)
                            .padding(.horizontal, 22)
                            .frame(height: 36)
                            .background(Capsule().fill(Theme.accent))
                    }
                    .buttonStyle(.plain)

                    Text(L.t("empty.sub"))
                        .font(.system(size: 12))
                        .foregroundColor(Theme.textMuted)

                    // Grille symétrique 2×2 parfaitement centrée (zéro ligne orpheline)
                    LazyVGrid(columns: gridColumns, spacing: 8) {
                        ForEach(formatGroups, id: \.0) { label, bg, fg in
                            Text(label)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(fg)
                                .frame(maxWidth: .infinity)
                                .frame(height: 26)
                                .background(Capsule().fill(bg))
                        }
                    }
                    .frame(maxWidth: 380)
                    .padding(.top, 4)
                }
                .padding(26)
                .frame(maxWidth: 520)
                .background(
                    RoundedRectangle(cornerRadius: Theme.rPanel, style: .continuous)
                        .fill(Theme.cardBg)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.rPanel, style: .continuous)
                        .strokeBorder(Theme.sepStrong, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                )
            }
            .padding(24)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .flatRoundCard(radius: Theme.rPanel, fill: Theme.mainBg)
    }
}
