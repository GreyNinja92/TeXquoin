#if DEBUG
import AppKit
import ScreenCaptureKit
import TeXquoinCore

/// Captures each screen of the window, for the README and for checking the design:
/// TeXquoin --root <empty folder> --snapshots <folder>
enum Snapshots {
    static func run(into folder: String) {
        let model = SetupModel.shared
        model.isPosing = true
        Task {
            let plan = TeXPlan(size: .everyday)
            let receipt = Receipt(year: 2026, plan: plan, installed: Date(timeIntervalSinceNow: -86_400 * 9), updated: Date(timeIntervalSinceNow: -86_400))
            let ours = ExistingTeX(root: URL(fileURLWithPath: "/usr/local/texquoin/2026"), year: 2026, isTeXquoin: true)
            let mac = ExistingTeX(root: URL(fileURLWithPath: "/usr/local/texlive/2025"), year: 2025, isTeXquoin: false)
            let installed = Dictionary(uniqueKeysWithValues: model.apps.map { ($0.id, Payload.State.current($0.version)) })
            let screens: [(String, () -> Void)] = [
                ("choose", { model.pretend(existing: nil, receipt: nil, states: [:]); model.phase = .choosing }),
                ("choose-existing", {
                    var some: [String: Payload.State] = [:]
                    if model.apps.count > 1 { some[model.apps[0].id] = .current("0.1.0"); some[model.apps[1].id] = .older("0.2.0"); model.chosenApps = [model.apps[1].id, model.apps[2].id] }
                    model.pretend(existing: mac, receipt: nil, states: some)
                }),
                ("working", {
                    model.phase = .working
                    model.work = .init(step: "Downloading packages", fraction: 0.46, package: "koma-script", remaining: .seconds(118))
                }),
                ("finished", { model.pretend(existing: ours, receipt: receipt, states: installed); model.phase = .finished }),
                ("manage", { model.phase = .managing }),
                ("uninstall", { model.pretend(existing: ours, receipt: receipt, states: installed, successor: mac); model.chooseWhatToRemove(pretending: true) }),
                ("uninstall-some", { model.pretend(existing: ours, receipt: receipt, states: installed); model.removesTeX = false; model.removedApps = [model.apps[1].id] }),
                ("removing", { model.phase = .working; model.work = .init(step: "Removing TeXgalley", kind: .removal) }),
                ("removed", { model.pretend(existing: nil, receipt: nil, states: [:]); model.phase = .removed }),
                ("failed", { model.work = .init(); model.phase = .failed(TeXInstaller.Failure.unverified.localizedDescription); model.log = ["…"] }),
            ]
            for look in ["dark", "light"] {
                NSApp.appearance = NSAppearance(named: look == "dark" ? .darkAqua : .aqua)
                model.chosenApps = Set(model.apps.map(\.id))
                for (name, show) in screens {
                    show()
                    try? await Task.sleep(for: .seconds(0.9))
                    await capture(to: "\(folder)/\(name)-\(look).png")
                }
            }
            exit(0)
        }
    }

    private static func capture(to path: String) async {
        guard let window = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else { return print("no window") }
        guard let content = try? await SCShareableContent.currentProcess,
              let target = content.windows.first(where: { $0.windowID == CGWindowID(window.windowNumber) }) else { return print("not shareable") }
        let configuration = SCStreamConfiguration()
        configuration.width = Int(window.frame.width * 2)
        configuration.height = Int(window.frame.height * 2)
        configuration.showsCursor = false
        configuration.ignoreShadowsSingleWindow = true
        configuration.shouldBeOpaque = false
        configuration.backgroundColor = .clear
        configuration.captureResolution = .best
        guard let image = try? await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: target), configuration: configuration) else { return print("no image") }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
#endif
