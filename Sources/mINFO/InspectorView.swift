import SwiftUI
import mINFOCore

struct InspectorView: View {
    @ObservedObject var state: AppState
    let file: MediaFile

    private let columns = [
        GridItem(.flexible(minimum: 260), spacing: 12, alignment: .top),
        GridItem(.flexible(minimum: 260), spacing: 12, alignment: .top)
    ]

    var body: some View {
        VStack(spacing: 12) {
            HeroCard(file: file, onReveal: { state.revealInFinder(file) })

            if state.viewMode == .raw {
                ScrollView([.vertical, .horizontal]) {
                    Text(file.rawText)
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundColor(Theme.text)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                }
                .flatRoundCard(radius: Theme.rCard, fill: Theme.sunken)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(file.cards) { card in
                            StreamCardView(card: card, showExtended: state.viewMode == .complete)
                        }
                    }
                    .padding(.bottom, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            HStack {
                let countText = state.files.count == 1 ? L.t("foot.file_loaded") : L.f("foot.files_loaded", state.files.count)
                Text(file.footerSummary.isEmpty ? countText : "\(countText) · \(file.footerSummary)")
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.textMuted)
                Spacer()
                Text(L.t("foot.readonly"))
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.textMuted)
            }
            .padding(.top, 8)
            .overlay(alignment: .top) {
                Rectangle().fill(Theme.sep).frame(height: 0.5)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
}

private struct HeroCard: View {
    let file: MediaFile
    let onReveal: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(file.fileName)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Theme.textStrong)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)

                    Button(action: onReveal) {
                        Text(file.url.path)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(Theme.accentText)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .buttonStyle(.plain)
                    .help(L.t("btn.finder"))
                }
                Spacer(minLength: 8)

                let isWarn = file.statusAlert.kind == .warning
                Text(file.statusAlert.message)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(isWarn ? Theme.pastelSubText : Theme.pastelAudText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(isWarn ? Theme.pastelSubBg : Theme.pastelAudBg))
                    .fixedSize()
            }

            FlowLayout(spacing: 6) {
                ForEach(file.chips) { chip in
                    HStack(spacing: 5) {
                        Text(chip.label)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textMuted)
                        Text(chip.value)
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundColor(Theme.textStrong)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.control))
                    .fixedSize()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .flatRoundCard(radius: Theme.rCard, fill: Theme.cardBg)
    }
}

private struct StreamCardView: View {
    let card: MediaStreamCard
    let showExtended: Bool

    var body: some View {
        let colors = Theme.badgeColors(for: card.kind)
        let rows = showExtended ? card.properties : card.properties.filter { !$0.isExtended }

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text(card.badgeLetter)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(colors.fg)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: Theme.rIco, style: .continuous).fill(colors.bg))

                Text(card.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textStrong)

                Spacer()

                Text(card.subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.textMuted)
                    .lineLimit(1)
            }
            .padding(.bottom, 8)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Theme.sep).frame(height: 0.5)
            }

            VStack(spacing: 5) {
                ForEach(rows) { prop in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(prop.label)
                            .font(.system(size: 12.5))
                            .foregroundColor(Theme.textMuted)
                            .fixedSize(horizontal: true, vertical: false)
                        Spacer(minLength: 8)
                        Text(prop.value)
                            .font(.system(size: 12.5, weight: (prop.isHighlighted || prop.isWarning) ? .semibold : .medium).monospacedDigit())
                            .foregroundColor(prop.isWarning ? Theme.pastelSubText : (prop.isHighlighted ? Theme.accentText : Theme.textStrong))
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .flatRoundCard(radius: Theme.rCard, fill: Theme.cardBg)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 800
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowH: CGFloat = 0
        var usedW: CGFloat = 0
        for sub in subviews {
            let sz = sub.sizeThatFits(.unspecified)
            if x + sz.width > maxW && x > 0 {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            x += sz.width + spacing
            usedW = max(usedW, x - spacing)
            rowH = max(rowH, sz.height)
        }
        return CGSize(width: proposal.width ?? usedW, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowH: CGFloat = 0
        for sub in subviews {
            let sz = sub.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowH + spacing
                rowH = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
    }
}
