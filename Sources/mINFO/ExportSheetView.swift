import SwiftUI
import AppKit
import UniformTypeIdentifiers
import mINFOCore

struct ExportSheetView: View {
    let file: MediaFile
    @Environment(\.dismiss) private var dismiss
    @State private var format: ExportFormat = .summary
    @State private var copied = false

    private var previewText: String {
        MediaExporter.render(file, format: format)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L.t("exp.title"))
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Theme.textStrong)
                Text(L.f("exp.sub", file.fileName))
                    .font(.system(size: 12.5))
                    .foregroundColor(Theme.textMuted)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            // Tuiles sans contour : aplat plein uniquement sur la sélection
            HStack(spacing: 8) {
                ForEach(ExportFormat.allCases) { fmt in
                    let isSelected = fmt == format
                    Button {
                        format = fmt
                    } label: {
                        VStack(spacing: 3) {
                            Text(fmt.title)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(isSelected ? Theme.onAccent : Theme.textStrong)
                            Text(fmt.subtitle)
                                .font(.system(size: 11))
                                .foregroundColor(isSelected ? Theme.onAccent.opacity(0.78) : Theme.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.rCard, style: .continuous)
                                .fill(isSelected ? Theme.accent : Theme.cardBg)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            ScrollView {
                Text(previewText)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundColor(Theme.text)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .frame(height: 180)
            .flatRoundCard(radius: Theme.rCard, fill: Theme.sunken)

            HStack(spacing: 8) {
                Spacer()
                Button(L.t("btn.cancel")) { dismiss() }
                    .buttonStyle(SheetButtonStyle(primary: false))
                Button(copied ? "✓ \(L.t("btn.copied"))" : L.t("btn.copy")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(previewText, forType: .string)
                    copied = true
                    Task {
                        try? await Task.sleep(nanoseconds: 1_200_000_000)
                        copied = false
                    }
                }
                .buttonStyle(SheetButtonStyle(primary: false))
                Button(L.t("btn.save")) { saveToFile() }
                    .buttonStyle(SheetButtonStyle(primary: true))
            }
        }
        .padding(24)
        .frame(width: 560)
    }

    private func saveToFile() {
        let panel = NSSavePanel()
        let base = (file.fileName as NSString).deletingPathExtension
        panel.nameFieldStringValue = "\(base)_info.\(format.fileExtension)"
        if panel.runModal() == .OK, let dest = panel.url {
            try? previewText.write(to: dest, atomically: true, encoding: .utf8)
            dismiss()
        }
    }
}

private struct SheetButtonStyle: ButtonStyle {
    let primary: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: primary ? .semibold : .medium))
            .foregroundColor(primary ? Theme.onAccent : Theme.text)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: Theme.rBtn, style: .continuous)
                    .fill(primary ? Theme.accent : Theme.control)
                    .opacity(configuration.isPressed ? 0.85 : 1)
            )
    }
}
