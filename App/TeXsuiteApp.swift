import SwiftUI

struct TeXsuiteApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Window("TeXsuite", id: "main") {
            ContentView(model: .shared)
                .frame(width: 720, height: 600)
                .containerBackground(.background, for: .window)
                .toolbar(removing: .title)
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
        .restorationBehavior(.disabled)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(after: .appInfo) {
                Button("Uninstall…") { SetupModel.shared.chooseWhatToRemove() }.disabled(!SetupModel.shared.canUninstall)
            }
            CommandGroup(replacing: .help) {
                Link("TeXsuite Help", destination: URL(string: "https://github.com/GreyNinja92/TeXsuite#readme")!)
                Link("TeX Live Documentation", destination: URL(string: "https://tug.org/texlive/doc.html")!)
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let i = CommandLine.arguments.firstIndex(of: "--snapshots"), i + 1 < CommandLine.arguments.count {
            Snapshots.run(into: CommandLine.arguments[i + 1])
        }
        if CommandLine.arguments.contains("--unattended") { SetupModel.shared.runUnattended() }
        #endif
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let model = SetupModel.shared
        guard model.isWorking else { return .terminateNow }
        if model.work.kind == .removal {
            Task {
                await model.stop()
                NSApp.reply(toApplicationShouldTerminate: true)
            }
            return .terminateLater
        }
        let alert = NSAlert()
        alert.messageText = "Stop setting up TeX?"
        alert.informativeText = "Set-up starts again from the beginning next time."
        alert.addButton(withTitle: "Keep Going")
        alert.addButton(withTitle: "Stop and Quit")
        guard alert.runModal() == .alertSecondButtonReturn else { return .terminateCancel }
        Task {
            await model.stop()
            NSApp.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
