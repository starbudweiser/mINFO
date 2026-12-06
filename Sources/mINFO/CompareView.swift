import SwiftUI
import mINFOCore

struct CompareView: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 12) {
            if let a = state.compareFileA, let b = state.compareFileB {
                let allRows = MediaDiff.compare(a, b, binaryUnits: state.useBinaryUnits)
                let diffCount = allRows.filter(\.isDifferent).count
                let rows = state.showDifferencesOnly ? allRows.filter(\.isDifferent) : allRows

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("cmp.title"))
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.textStrong)
                        Text(diffCount > 0 ? L.f("cmp.diffs", diffCount, allRows.count) : L.t("cmp.no_diff"))
                            .font(.system(size: 12))
                            .foregroundColor(Theme.accentText)
                    }
                    Spacer()
                    Text(diffCount > 0 ? "⚠ \(L.t("cmp.warn_diff"))" : "✓ \(L.t("cmp.ok_same"))")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(diffCount > 0 ? Theme.pastelSubText : Theme.pastelAudText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(diffCount > 0 ? Theme.pastelSubBg : Theme.pastelAudBg))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .flatRoundCard(radius: Theme.rCard, fill: Theme.cardBg)

                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Text(L.t("cmp.property"))
                            .frame(width: 150, alignment: .leading)
                        Text("A · \(a.fileName)")
                            .lineLimit(1).truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("B · \(b.fileName)")
                            .lineLimit(1).truncationMode(.middle)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Theme.textStrong)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Theme.control)

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(rows) { row in
                                HStack(spacing: 12) {
                                    Text(row.label)
                                        .foregroundColor(Theme.textMuted)
                                        .frame(width: 150, alignment: .leading)
                                    Text(row.valueA)
                                        .foregroundColor(Theme.text)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(row.valueB)
                                        .font(.system(size: 12.5, weight: row.isDifferent ? .semibold : .regular).monospacedDigit())
                                        .foregroundColor(row.isBetterSize ? Theme.pastelAudText : (row.isDifferent ? Theme.pastelSubText : Theme.text))
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .font(.system(size: 12.5).monospacedDigit())
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(row.isDifferent ? Theme.diffRowBg : Color.clear)
                                .overlay(alignment: .bottom) {
                                    Rectangle().fill(Theme.sep).frame(height: 0.5)
                                }
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Theme.rCard, style: .continuous))
                .flatRoundCard(radius: Theme.rCard, fill: Theme.cardBg)

                HStack {
                    Text(L.t("foot.cmp_legend"))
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
            } else {
                Spacer()
                Text(L.t("cmp.need_two"))
                    .font(.system(size: 13))
                    .foregroundColor(Theme.textMuted)
                Spacer()
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
}
