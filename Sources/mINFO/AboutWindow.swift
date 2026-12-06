import AppKit
import SwiftUI
import mINFOCore

@MainActor
final class AboutWindowController {
    static let shared = AboutWindowController()
    private var window: NSWindow?

    func show() {
        if let w = window {
            centerOnMainWindow(w)
            w.makeKeyAndOrderFront(nil)
            return
        }
        let host = NSHostingController(rootView: AboutView())
        let w = NSWindow(contentViewController: host)
        w.title = L.t("about.title")
        w.styleMask = [.titled, .closable]
        w.backgroundColor = Theme.bgNS
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isReleasedWhenClosed = false
        w.setContentSize(NSSize(width: 356, height: 420))
        centerOnMainWindow(w)
        w.makeKeyAndOrderFront(nil)
        self.window = w
    }
}

private struct AboutView: View {
    private var versionString: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Version \(v) (\(b))"
    }

    var body: some View {
        VStack(spacing: 12) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 84, height: 84)
            }

            VStack(spacing: 4) {
                Theme.brandedTitle("mINFO", size: 17, weight: .bold)
                Text(versionString)
                    .font(.system(size: 12))
                    .foregroundColor(Theme.textMuted)
            }

            Text(L.t("about.desc"))
                .font(.system(size: 12))
                .foregroundColor(Theme.text)
                .multilineTextAlignment(.center)
                .padding(.top, 4)

            Text("Starbudweiser & Gemini (Google)")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Theme.textStrong)

            Text(L.t("about.license"))
                .font(.system(size: 12))
                .foregroundColor(Theme.text)

            Text(L.t("about.warranty"))
                .font(.system(size: 12))
                .foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center)

            Text(L.t("about.origin"))
                .font(.system(size: 12))
                .foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center)

            Button {
                if let url = URL(string: "https://github.com/sponsors/starbudweiser") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                Text(L.t("about.support"))
                    .font(.system(size: 12))
                    .underline()
                    .foregroundColor(Theme.text)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .padding(28)
        .frame(width: 356)
        .background(Theme.bg)
    }
}
