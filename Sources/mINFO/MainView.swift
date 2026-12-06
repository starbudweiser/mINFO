import SwiftUI
import AppKit
import UniformTypeIdentifiers
import mINFOCore

struct MainView: View {
    @ObservedObject var state: AppState
    @State private var isDropTargeted = false

    var body: some View {
        VStack(spacing: 6) {
            TitleBarView(state: state)
                .frame(height: 36)

            if state.files.isEmpty {
                EmptyDropView(state: state)
            } else {
                HStack(spacing: 8) {
                    SidebarView(state: state)
                        .frame(width: 280)

                    Group {
                        if state.workspaceMode == .compare {
                            CompareView(state: state)
                        } else if let file = state.selectedFile {
                            InspectorView(state: state, file: file)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .flatRoundCard(radius: Theme.rPanel, fill: Theme.mainBg)
                }
            }
        }
        .padding(.top, 6)
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
        .background(Theme.bg)
        .ignoresSafeArea(.container, edges: .top)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
        .sheet(isPresented: $state.showExportSheet) {
            if let file = state.selectedFile {
                ExportSheetView(file: file)
                    .flatRoundSheet()
            }
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                handled = true
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    var url: URL?
                    if let data = item as? Data {
                        url = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let u = item as? URL {
                        url = u
                    }
                    if let url {
                        Task { @MainActor in
                            state.openURLs([url])
                        }
                    }
                }
            }
        }
        return handled
    }
}

struct TitleBarView: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 10) {
            // Départ du nom après les trois boutons de fenêtre macOS
            HStack(spacing: 0) {
                Theme.brandedTitle("mINFO", size: 15, weight: .bold)
            }
            .padding(.leading, 76)
            .frame(width: 280, alignment: .leading)

            if !state.files.isEmpty {
                if state.workspaceMode == .compare {
                    SegmentedCapsule(
                        items: [
                            (WorkspaceMode.inspector, L.t("mode.inspector")),
                            (WorkspaceMode.compare, "\(L.t("mode.compare")) (2)")
                        ],
                        selection: $state.workspaceMode
                    )
                } else {
                    SegmentedCapsule(
                        items: InspectorViewMode.allCases.map { ($0, $0.label) },
                        selection: $state.viewMode
                    )
                }

                Spacer(minLength: 8)

                if state.workspaceMode == .compare {
                    ToolbarFlatButton(
                        title: L.t("btn.diff_only"),
                        isActive: state.showDifferencesOnly
                    ) {
                        state.showDifferencesOnly.toggle()
                    }
                    ToolbarFlatButton(title: L.t("btn.copy_table")) {
                        if let a = state.compareFileA, let b = state.compareFileB {
                            let rows = MediaDiff.compare(a, b, binaryUnits: state.useBinaryUnits)
                            let filtered = state.showDifferencesOnly ? rows.filter(\.isDifferent) : rows
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(MediaExporter.comparisonTable(a: a, b: b, rows: filtered), forType: .string)
                        }
                    }
                } else {
                    if state.files.count >= 2 {
                        ToolbarFlatButton(title: L.t("btn.compare")) {
                            state.workspaceMode = .compare
                        }
                    }
                    ToolbarFlatButton(title: state.copiedToast ? "✓ \(L.t("btn.copied"))" : L.t("btn.copy_summary")) {
                        state.copySummary()
                    }
                    ToolbarFlatButton(title: L.t("btn.export")) {
                        state.showExportSheet = true
                    }
                }
            } else {
                Spacer()
                ToolbarFlatButton(title: L.t("btn.settings")) {
                    SettingsWindowController.shared.show()
                }
            }
        }
        .padding(.trailing, 8)
    }
}

struct SegmentedCapsule<T: Hashable>: View {
    let items: [(T, String)]
    @Binding var selection: T

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items, id: \.0) { value, title in
                let isSelected = selection == value
                Button {
                    selection = value
                } label: {
                    Text(title)
                        .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                        .foregroundColor(isSelected ? Theme.onAccent : Theme.textMuted)
                        .padding(.horizontal, 11)
                        .frame(height: 22)
                        .background(
                            Capsule()
                                .fill(isSelected ? Theme.accent : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(
            Capsule()
                .fill(Theme.sideBg)
        )
        .overlay(
            Capsule()
                .strokeBorder(Theme.sep, lineWidth: 0.5)
        )
    }
}

struct ToolbarFlatButton: View {
    let title: String
    var isPrimary: Bool = false
    var isActive: Bool = false
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: (isPrimary || isActive) ? .semibold : .medium))
                .foregroundColor((isPrimary || isActive) ? Theme.onAccent : Theme.text)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(
                    RoundedRectangle(cornerRadius: Theme.rBtn, style: .continuous)
                        .fill((isPrimary || isActive) ? Theme.accent : (hovered ? Theme.controlHover : Theme.control))
                )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

struct SidebarView: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 10) {
            if state.workspaceMode == .inspector {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textMuted)
                    TextField(L.t("side.filter"), text: $state.filterText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.text)
                }
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Capsule().fill(Theme.control))
            }

            HStack {
                Text((state.workspaceMode == .compare ? L.t("side.compared_files") : L.t("side.opened_files")).uppercased())
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(0.5)
                    .foregroundColor(Theme.textMuted)
                Spacer()
                Text("\(state.workspaceMode == .compare ? min(2, state.files.count) : state.filteredFiles.count)")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundColor(Theme.textMuted)
            }
            .padding(.horizontal, 6)

            ScrollView {
                LazyVStack(spacing: 3) {
                    if state.workspaceMode == .compare {
                        ForEach(state.files) { file in
                            let isA = file.id == state.compareFileA?.id
                            let isB = file.id == state.compareFileB?.id
                            FileRowView(
                                file: file,
                                isSelected: isA || isB,
                                overrideBadge: isA ? "A" : (isB ? "B" : nil),
                                onSelect: {
                                    if !isA && !isB {
                                        state.compareTargetID = file.id
                                    }
                                },
                                onRemove: { state.removeFile(file) },
                                onReveal: { state.revealInFinder(file) }
                            )
                        }
                    } else {
                        ForEach(state.filteredFiles) { file in
                            FileRowView(
                                file: file,
                                isSelected: file.id == state.selectedFile?.id,
                                overrideBadge: nil,
                                onSelect: { state.selectedFileID = file.id },
                                onRemove: { state.removeFile(file) },
                                onReveal: { state.revealInFinder(file) }
                            )
                        }
                    }
                }
            }

            VStack(spacing: 8) {
                Divider().overlay(Theme.sep)
                if state.workspaceMode == .compare {
                    Button {
                        state.swapComparison()
                    } label: {
                        Text(L.t("btn.swap_ab"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Theme.text)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .background(RoundedRectangle(cornerRadius: Theme.rBtn, style: .continuous).fill(Theme.control))
                    }
                    .buttonStyle(.plain)
                } else {
                    Text(L.t("side.drop_hint"))
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textMuted)
                        .multilineTextAlignment(.center)
                        .padding(9)
                        .frame(maxWidth: .infinity)
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.rCard, style: .continuous)
                                .strokeBorder(Theme.sepStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        )

                    Button {
                        state.presentOpenPanel()
                    } label: {
                        Text(L.t("btn.open_files"))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(Theme.onAccent)
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .background(RoundedRectangle(cornerRadius: Theme.rBtn, style: .continuous).fill(Theme.accent))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .flatRoundCard(radius: Theme.rPanel, fill: Theme.sideBg)
    }
}

struct FileRowView: View {
    let file: MediaFile
    let isSelected: Bool
    let overrideBadge: String?
    let onSelect: () -> Void
    let onRemove: () -> Void
    let onReveal: () -> Void
    @State private var hovered = false

    var body: some View {
        let colors = Theme.fileBadgeColors(for: file)
        Button(action: onSelect) {
            HStack(spacing: 9) {
                Text(overrideBadge ?? String(file.fileExtension.prefix(4)))
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(colors.fg)
                    .frame(width: 28, height: 28)
                    .background(RoundedRectangle(cornerRadius: Theme.rIco, style: .continuous).fill(colors.bg))

                VStack(alignment: .leading, spacing: 1) {
                    Text(file.fileName)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(Theme.textStrong)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .layoutPriority(1)
                        .help(file.fileName)

                    Text(file.sidebarSubtitle)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.textMuted)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }

                Spacer(minLength: 4)

                if let badge = file.sidebarBadge {
                    Text(badge)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(file.sidebarBadgeIsWarning ? Theme.pastelSubText : Theme.pastelMkvText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(file.sidebarBadgeIsWarning ? Theme.pastelSubBg : Theme.pastelMkvBg))
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: Theme.rRow, style: .continuous)
                    .fill(isSelected ? Theme.rowSelected : (hovered ? Theme.rowHover : Color.clear))
            )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .contextMenu {
            Button(L.t("btn.finder"), action: onReveal)
            Divider()
            Button(L.t("btn.remove"), role: .destructive, action: onRemove)
        }
    }
}
