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
                    .font(.ui(13))
                    .foregroundColor(Theme.textMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)

                VStack(spacing: 12) {
                    Button {
                        state.presentOpenPanel()
                    } label: {
                        Text(L.t("btn.open_files"))
                            .font(.ui(13, .semibold))
                            .foregroundColor(Theme.onAccent)
                            .padding(.horizontal, 22)
                            .frame(minHeight: 36)
                            .background(Capsule().fill(Theme.accent))
                    }
                    .buttonStyle(.plain)

                    Text(L.t("empty.sub"))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .font(.ui(12))
                        .foregroundColor(Theme.textMuted)

                    // Grille symétrique 2×2 parfaitement centrée (zéro ligne orpheline)
                    LazyVGrid(columns: gridColumns, spacing: 8) {
                        ForEach(formatGroups, id: \.0) { label, bg, fg in
                            Text(label)
                                .font(.ui(11.5, .semibold))
                                .foregroundColor(fg)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 26)
                                .background(Capsule().fill(bg))
                        }
                    }
                    .frame(maxWidth: Look.t(380))
                    .padding(.top, 4)
                }
                .padding(26)
                .frame(maxWidth: Look.t(520))
                .background(
                    RoundedRectangle(cornerRadius: Theme.rPanel, style: .continuous)
                        .fill(Theme.cardBg)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.rPanel, style: .continuous)
                        .strokeBorder(Theme.sepStrong, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                )

                if !state.isFinderExtensionEnabled {
                    HStack(spacing: 12) {
                        Text(L.t("ext.banner"))
                            .font(.ui(12))
                            .foregroundColor(Theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                        ToolbarFlatButton(title: L.t("btn.enable_ext"), isPrimary: true) {
                            state.activateFinderExtension()
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .flatRoundCard(radius: Theme.rCard, fill: Theme.cardBg)
                }
            }
            .padding(24)
            .onAppear { state.refreshFinderExtensionStatus() }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .flatRoundCard(radius: Theme.rPanel, fill: Theme.mainBg)
    }
}
