import SwiftUI
import AppKit
import mINFOCore

@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?

    func show() {
        if let w = window {
            centerOnMainWindow(w)
            w.makeKeyAndOrderFront(nil)
            return
        }
        let view = SettingsView(state: AppState.shared, updater: Updater.shared)
        let host = NSHostingController(rootView: view)
        let w = NSWindow(contentViewController: host)
        w.title = L.t("set.title")
        w.styleMask = [.titled, .closable]
        w.backgroundColor = Theme.bgNS
        w.titlebarAppearsTransparent = true
        w.isReleasedWhenClosed = false
        w.setContentSize(NSSize(width: 680, height: min(760, (NSScreen.main?.visibleFrame.height ?? 800) - 80)))
        centerOnMainWindow(w)
        w.makeKeyAndOrderFront(nil)
        self.window = w
    }
}

struct SettingsView: View {
    @ObservedObject var state: AppState
    @ObservedObject var updater: Updater

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 16) {
            SettingsGroup(title: L.t("set.sec.appearance")) {
                SettingsRow(title: L.t("set.theme"), subtitle: L.t("set.theme_sub")) {
                    SegmentedCapsule(
                        items: AppThemePreference.allCases.map { ($0, $0.label) },
                        selection: $state.themePreference
                    )
                }
                Divider().overlay(Theme.sep)
                SettingsRow(title: L.t("look.legible"), subtitle: nil) {
                    Toggle("", isOn: $state.legibleFont)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(Theme.pastelAud)
                }
                Divider().overlay(Theme.sep)
                SettingsRow(title: L.t("look.textSize"), subtitle: nil, stacked: true) {
                    SegmentedCapsule(items: Look.textSizes.map { ($0, InterfaceZoom.label($0)) }, selection: $state.textSize)
                }
                Divider().overlay(Theme.sep)
                SettingsRow(title: L.t("look.size"), subtitle: nil, stacked: true) {
                    SegmentedCapsule(
                        items: (AppDelegate.shared?.availableZooms ?? [1]).map { ($0, InterfaceZoom.label($0)) },
                        selection: Binding(get: { state.shownZoom }, set: { AppDelegate.shared?.setZoom($0) })
                    )
                }
                Divider().overlay(Theme.sep)
                SettingsRow(title: L.t("set.default_view"), subtitle: nil) {
                    SegmentedCapsule(
                        items: InspectorViewMode.allCases.map { ($0, $0.label) },
                        selection: $state.viewMode
                    )
                }
            }

            SettingsGroup(title: L.t("set.sec.analysis")) {
                SettingsRow(title: L.t("set.vfr_warn"), subtitle: L.t("set.vfr_warn_sub")) {
                    Toggle("", isOn: $state.flagVFR)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(Theme.pastelAud)
                }
                Divider().overlay(Theme.sep)
                SettingsRow(title: L.t("set.binary_units"), subtitle: L.t("set.binary_units_sub")) {
                    Toggle("", isOn: $state.useBinaryUnits)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(Theme.pastelAud)
                }
            }

            SettingsGroup(title: L.t("set.sec.finder")) {
                SettingsRow(title: L.t("set.finder_menu"), subtitle: L.t("set.finder_menu_sub")) {
                    HStack(spacing: 8) {
                        Text(state.isFinderExtensionEnabled ? L.t("ext.status.active") : L.t("ext.status.inactive"))
                            .font(.ui(11, .semibold))
                            .foregroundColor(state.isFinderExtensionEnabled ? Theme.pastelAudText : Theme.pastelSubText)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(state.isFinderExtensionEnabled ? Theme.pastelAudBg : Theme.pastelSubBg))

                        if state.isFinderExtensionEnabled {
                            ToolbarFlatButton(title: L.t("btn.manage_ext")) {
                                state.openFinderExtensionSettings()
                            }
                        } else {
                            ToolbarFlatButton(title: L.t("btn.enable_ext"), isPrimary: true) {
                                state.activateFinderExtension()
                            }
                        }
                    }
                }
            }
            .onAppear { state.refreshFinderExtensionStatus() }

            SettingsGroup(title: L.t("set.sec.updates")) {
                SettingsRow(title: L.t("upd.auto"), subtitle: L.t("upd.auto_sub")) {
                    Toggle("", isOn: $updater.autoUpdate)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(Theme.pastelAud)
                }
                Divider().overlay(Theme.sep)
                SettingsRow(title: "Version \(updater.currentVersion)", subtitle: updateStatusText) {
                    if case .available = updater.state {
                        ToolbarFlatButton(title: L.t("upd.install"), isPrimary: true) {
                            Task { await updater.install() }
                        }
                    } else {
                        ToolbarFlatButton(title: L.t("upd.check")) {
                            Task { await updater.check() }
                        }
                    }
                }
            }
        }
        .padding(20)
        }
        .frame(width: 680, height: min(760, (NSScreen.main?.visibleFrame.height ?? 800) - 80))
        .background(Theme.bg)
        .id(state.lookID)
    }

    private var updateStatusText: String? {
        switch updater.state {
        case .idle: return nil
        case .checking: return L.t("upd.checking")
        case .upToDate: return L.t("upd.uptodate")
        case .available(let v): return L.f("upd.available", v)
        case .downloading: return L.t("upd.downloading")
        case .failed(let msg): return msg
        }
    }
}

private struct SettingsGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.ui(12, .semibold))
                .foregroundColor(Theme.textMuted)
                .padding(.leading, 8)
            VStack(spacing: 0) {
                content()
            }
            .flatRoundCard(radius: Theme.rPanel, fill: Theme.sideBg)
        }
    }
}

private struct SettingsRow<Control: View>: View {
    let title: String
    let subtitle: String?
    var stacked = false
    @ViewBuilder let control: () -> Control

    var body: some View {
        let layout = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 14))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
                    .font(.ui(13))
                    .foregroundColor(Theme.textStrong)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.ui(11.5))
                        .foregroundColor(Theme.textMuted)
                }
            }
            if !stacked { Spacer(minLength: 10) }
            control()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
