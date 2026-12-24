import SwiftUI
import TeXsuiteCore

struct ContentView: View {
    @Bindable var model: SetupModel

    var body: some View {
        Group {
            switch model.phase {
            case .choosing: ChooseView(model: model)
            case .working: WorkingView(model: model)
            case .finished: FinishedView(model: model)
            case .managing: ManageView(model: model)
            case .failed(let why): FailedView(model: model, why: why)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.opacity)
        .animation(.smooth(duration: 0.25), value: model.phase)
        .background(alignment: .top) {
            // The colours of the three apps, faintly, behind the glass.
            LinearGradient(colors: [.blue.opacity(0.20), .orange.opacity(0.10), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(height: 320)
                .mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom))
                .ignoresSafeArea()
        }
        .sheet(isPresented: $model.showsLog) { LogView(model: model) }
    }
}

// MARK: Pieces

private struct Header: View {
    var title: String
    var subtitle: String
    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 84, height: 84).accessibilityHidden(true)
            Text(title).font(.system(size: 26, weight: .semibold))
            Text(subtitle).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct AppIcon: View {
    var app: PayloadApp
    var size: CGFloat
    var body: some View {
        if let folder = SetupModel.shared.payload?.folder, let image = NSImage(contentsOf: folder.appendingPathComponent("\(app.name).png")) {
            Image(nsImage: image).resizable().interpolation(.high).frame(width: size, height: size).accessibilityHidden(true)
        }
    }
}

/// A selectable glass card.
private struct Card<Content: View>: View {
    var isOn: Bool
    var action: () -> Void
    @ViewBuilder var content: Content
    var body: some View {
        Button(action: action) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(12)
                .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .glassEffect(isOn ? .regular.tint(.accentColor.opacity(0.18)).interactive() : .regular.interactive(), in: .rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 1.5) }
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct SectionTitle: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.headline).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader) }
}

// MARK: Choosing

private struct ChooseView: View {
    @Bindable var model: SetupModel

    var body: some View {
        VStack(spacing: 18) {
            Header(title: "Welcome to TeXsuite", subtitle: "TeX for your Mac, and three apps to use it with.")
                .padding(.top, 8)
            VStack(spacing: 8) {
                SectionTitle("Apps")
                HStack(spacing: 12) { ForEach(model.apps) { app in appCard(app) } }.frame(height: 118)
            }
            VStack(spacing: 8) {
                SectionTitle("TeX")
                HStack(spacing: 12) {
                    if let existing = model.existing, !existing.isTeXsuite {
                        texCard(.keep, title: "Keep Yours", detail: "\(existing.title) stays as it is", size: nil)
                    }
                    texCard(.install(.small), title: "Small", detail: "The essentials. Add packages as you need them", size: .small)
                    texCard(.install(.everyday), title: "Everyday", detail: "Papers, theses, slides and journal classes", size: .everyday)
                    texCard(.install(.full), title: "Everything", detail: "Every package in TeX Live", size: .full)
                }
                .frame(height: 96)
            }
            Spacer(minLength: 0)
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.summary)
                    if case .install = model.choice, let existing = model.existing, !existing.isTeXsuite {
                        Text("\(existing.title) stays installed. macOS asks for your password now, and again to switch.").foregroundStyle(.secondary)
                    } else if case .install = model.choice {
                        Text("macOS asks for your password once.").foregroundStyle(.secondary)
                    }
                }
                .font(.callout)
                Spacer()
                if model.receipt != nil { Button("Cancel") { model.leave() }.buttonStyle(.glass).controlSize(.extraLarge).keyboardShortcut(.cancelAction) }
                Button("Install") { model.start() }
                    .buttonStyle(.glassProminent).controlSize(.extraLarge).keyboardShortcut(.defaultAction).disabled(!model.canStart)
            }
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 26)
    }

    private func appCard(_ app: PayloadApp) -> some View {
        let state = model.state(app)
        let isOn = model.chosenApps.contains(app.id)
        let detail: String = switch state {
        case .missing: app.summary
        case .older(let version): "Update \(version) to \(app.version)"
        case .current(let version): "Version \(version) is installed"
        case .other: "Another app has this name"
        }
        return Card(isOn: isOn) {
            if isOn { model.chosenApps.remove(app.id) } else { model.chosenApps.insert(app.id) }
        } content: {
            HStack(alignment: .center, spacing: 10) {
                AppIcon(app: app, size: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name).fontWeight(.semibold)
                    Text(detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .overlay(alignment: .topTrailing) { if model.needsInstall(app) { mark(isOn) } }
        }
        .disabled(!model.needsInstall(app))
    }

    private func texCard(_ choice: SetupModel.TeXChoice, title: String, detail: String, size: TeXSize?) -> some View {
        Card(isOn: model.choice == choice) { model.choice = choice } content: {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(title).fontWeight(.semibold)
                    Spacer()
                    mark(model.choice == choice)
                }
                Text(detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
    }

    private func mark(_ isOn: Bool) -> some View {
        Image(systemName: isOn ? "checkmark.circle.fill" : "circle").foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary)).accessibilityHidden(true)
    }
}

// MARK: Working

private struct WorkingView: View {
    @Bindable var model: SetupModel

    var body: some View {
        VStack(spacing: 26) {
            Spacer()
            Header(title: model.work.isUpdate ? "Updating TeX" : "Setting Up", subtitle: "You can keep using your Mac. This window can stay in the background.")
            VStack(spacing: 10) {
                ProgressView(value: model.work.fraction).progressViewStyle(.linear)
                HStack {
                    Text(model.work.step).contentTransition(.opacity)
                    if !model.work.package.isEmpty { Text(model.work.package).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle) }
                    Spacer()
                    if let remaining = model.work.remaining { Text(Self.describe(remaining)).foregroundStyle(.secondary).monospacedDigit() }
                }
                .font(.callout)
            }
            .padding(20)
            .glassEffect(.regular, in: .rect(cornerRadius: 22))
            .frame(width: 520)
            .accessibilityElement(children: .combine)
            Spacer()
            HStack {
                Button("Show Log") { model.showsLog = true }.buttonStyle(.glass)
                Spacer()
                Button("Stop") { Task { await model.stop() } }.buttonStyle(.glass).keyboardShortcut(.cancelAction)
            }
            .controlSize(.large)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 26)
    }

    static func describe(_ duration: Duration) -> String {
        let seconds = Int(duration.components.seconds)
        if seconds < 60 { return "Less than a minute left" }
        let minutes = Int((Double(seconds) / 60).rounded())
        return minutes == 1 ? "About a minute left" : "About \(minutes) minutes left"
    }
}

// MARK: Finished

private struct FinishedView: View {
    @Bindable var model: SetupModel
    private var installed: [PayloadApp] { model.apps.filter { if case .current = model.state($0) { true } else { false } } }

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Header(title: "Ready to Write", subtitle: subtitle)
            HStack(spacing: 14) {
                ForEach(installed) { app in
                    Button { model.open(app) } label: {
                        VStack(spacing: 8) {
                            AppIcon(app: app, size: 76)
                            Text(app.name).fontWeight(.semibold)
                            Text(app.summary).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
                        }
                        .padding(16)
                        .frame(width: 176, height: 172)
                        .contentShape(.rect(cornerRadius: 22))
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22))
                    .accessibilityLabel("Open \(app.name)")
                }
            }
            Spacer()
            HStack {
                Text("Open TeXsuite again to update or remove TeX.").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Done") { NSApp.terminate(nil) }.buttonStyle(.glassProminent).controlSize(.extraLarge).keyboardShortcut(.defaultAction)
            }
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 26)
    }

    private var subtitle: String {
        guard let tex = model.existing else { return "The apps are in your Applications folder." }
        return "\(tex.title) is set up, and the apps are in your Applications folder."
    }
}

// MARK: Managing

private struct ManageView: View {
    @Bindable var model: SetupModel
    @State private var confirmsRemoval = false

    var body: some View {
        VStack(spacing: 20) {
            Header(title: "TeXsuite", subtitle: "Everything you need is installed.").padding(.top, 8)
            if let receipt = model.receipt {
                VStack(spacing: 8) {
                    SectionTitle("TeX")
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: "TeX Live \(receipt.year)").fontWeight(.semibold)
                            Text("\(receipt.plan.size.title) set. \(receipt.updated.map { "Updated \($0.formatted(.relative(presentation: .named)))" } ?? "Installed \(receipt.installed.formatted(.relative(presentation: .named)))").")
                                .font(.callout).foregroundStyle(.secondary)
                            if let existing = model.existing, !existing.isTeXsuite {
                                Text("Your apps are using \(existing.title) instead.").font(.callout).foregroundStyle(.orange)
                            }
                        }
                        Spacer()
                        Menu("More") {
                            Button("Install a Different Set…") { model.phase = .choosing }
                            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([model.layout.texRoot(receipt.year)]) }
                            Divider()
                            Button("Remove TeX…", role: .destructive) { confirmsRemoval = true }
                        }
                        .menuStyle(.button).buttonStyle(.glass).fixedSize()
                        Button("Update Packages") { model.update() }.buttonStyle(.glassProminent)
                    }
                    .controlSize(.large)
                    .padding(18)
                    .glassEffect(.regular, in: .rect(cornerRadius: 22))
                }
            }
            VStack(spacing: 8) {
                SectionTitle("Apps")
                VStack(spacing: 0) {
                    ForEach(model.apps) { app in
                        row(app)
                        if app.id != model.apps.last?.id { Divider().padding(.leading, 68) }
                    }
                }
                .padding(.vertical, 4)
                .glassEffect(.regular, in: .rect(cornerRadius: 22))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 26)
        .confirmationDialog("Remove TeX Live from this Mac?", isPresented: $confirmsRemoval) {
            Button("Move to Trash", role: .destructive) { model.removeTeX() }
        } message: {
            Text("TeXsuite’s TeX goes to the Trash. The apps stay, but can’t typeset without another TeX. Your documents and anything in texmf-local aren’t touched.")
        }
    }

    private func row(_ app: PayloadApp) -> some View {
        HStack(spacing: 12) {
            AppIcon(app: app, size: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(app.name).fontWeight(.semibold)
                Text(app.summary).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            switch model.state(app) {
            case .current(let version):
                Text(version).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                Button("Open") { model.open(app) }.buttonStyle(.glass).accessibilityLabel("Open \(app.name)")
            case .older: Button("Update") { model.installApp(app) }.buttonStyle(.glass).accessibilityLabel("Update \(app.name)")
            case .missing: Button("Install") { model.installApp(app) }.buttonStyle(.glass).accessibilityLabel("Install \(app.name)")
            case .other: Text("Another app has this name").font(.callout).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }
}

// MARK: Failure and log

private struct FailedView: View {
    @Bindable var model: SetupModel
    var why: String

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 48)).foregroundStyle(.orange).accessibilityHidden(true)
            Text("Set-up didn’t finish").font(.system(size: 26, weight: .semibold))
            Text(why).multilineTextAlignment(.center).foregroundStyle(.secondary).frame(maxWidth: 460).textSelection(.enabled)
            Spacer()
            HStack {
                if !model.log.isEmpty { Button("Show Log") { model.showsLog = true }.buttonStyle(.glass) }
                Spacer()
                Button("Back") { model.leave() }.buttonStyle(.glassProminent).keyboardShortcut(.defaultAction)
            }
            .controlSize(.extraLarge)
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 26)
    }
}

private struct LogView: View {
    @Bindable var model: SetupModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            ScrollView {
                Text(model.log.suffix(1500).joined(separator: "\n"))
                    .font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(12)
            }
            .defaultScrollAnchor(.bottom)
            .background(.background.secondary, in: .rect(cornerRadius: 12))
            HStack {
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(model.log.joined(separator: "\n"), forType: .string)
                }
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 640, height: 440)
    }
}
