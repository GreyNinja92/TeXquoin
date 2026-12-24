import Foundation

/// Takes away what TeXsuite installed. Everything goes to the Trash, and whatever people made or
/// added themselves stays.
public struct Uninstaller: Sendable {
    public var layout: Layout
    public init(layout: Layout) { self.layout = layout }

    public enum Failure: Error, Equatable, LocalizedError {
        case app(String), tex(String)
        public var errorDescription: String? {
            switch self {
            case .app(let name): "macOS didn’t let TeXsuite move \(name) to the Trash. Drag it there from your Applications folder."
            case .tex(let path): "TeX couldn’t be moved to the Trash. It’s now in \(path)."
            }
        }
    }

    /// Every TeX of TeXsuite's here, finished or not, and any that is still registered.
    public var years: [Int] {
        func names(_ folder: URL) -> [String] {
            isFolder(folder) ? (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] : []
        }
        func year(_ name: Substring) -> Int? { name.count == 4 ? Int(name).flatMap { (2000..<2100).contains($0) ? $0 : nil } : nil }
        let installed = names(layout.base).compactMap { year($0[...]) }
        let registered = names(layout.distributions).compactMap { $0.wholeMatch(of: /TeXsuite-(\d{4})\.texdist/).flatMap { year($0.1) } }
        return Set(installed + registered).sorted()
    }

    /// Whether `texmf-local` has anything in it that TeX Live didn't put there. If in doubt, it does.
    public var hasOwnFiles: Bool {
        guard exists(layout.local) else { return false }
        guard isFolder(layout.local) else { return true }
        var unreadable = false
        let all = FileManager.default.enumerator(at: layout.local, includingPropertiesForKeys: [.isDirectoryKey]) { _, _ in unreadable = true; return false }
        while let url = all?.nextObject() as? URL {
            if isFolder(url) || ["ls-R", ".DS_Store"].contains(url.lastPathComponent) { continue }
            return true
        }
        return unreadable || all == nil
    }

    /// The TeX that takes over once TeXsuite's is gone.
    public var successor: ExistingTeX? {
        if let now = ExistingTeX.find(layout), !now.isTeXsuite { return now }
        return ExistingTeX.find(layout, texbin: layout.defaultTeX.deletingLastPathComponent().appendingPathComponent("BeforeTeXsuite/Programs/texbin"))
    }

    /// Moves TeX aside, lets an administrator take away its links, then puts it in the Trash. If
    /// permission is refused, TeX goes back where it was. Moving it first leaves its folder empty,
    /// so the one script can take that away too, without ever deleting anything with files in it.
    public func removeTeX(asAdministrator run: @Sendable (String) async throws -> Void) async throws {
        let years = years
        guard !years.isEmpty else { return }
        let fm = FileManager.default
        let script = years.map(layout.deactivateScript).joined() + layout.tidyScript()
        let leaving = (years.map(layout.texRoot) + [layout.receipt] + (hasOwnFiles ? [] : [layout.local])).filter(exists)
        guard !leaving.isEmpty else { return try await run(script) }

        // On the same volume, so moving there and back is only a rename.
        let work = try fm.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: layout.base, create: true)
        let aside = work.appendingPathComponent("TeX from TeXsuite")
        var moved: [URL] = []
        do {
            try fm.createDirectory(at: aside, withIntermediateDirectories: false)
            for url in leaving {
                try fm.moveItem(at: url, to: aside.appendingPathComponent(url.lastPathComponent))
                moved.append(url)
            }
            try await run(script)
        } catch {
            for url in moved {
                do { try fm.moveItem(at: aside.appendingPathComponent(url.lastPathComponent), to: url) } catch { throw Failure.tex(aside.path) }
            }
            rmdir(aside.path)
            rmdir(work.path)
            throw error
        }
        do { try layout.trash(aside) } catch { throw Failure.tex(aside.path) }
        rmdir(work.path)
    }

    /// Moves an app to the Trash, unless it's a different app with the same name.
    public func remove(_ app: PayloadApp, of payload: Payload, from applications: URL) throws {
        switch payload.state(of: app, in: applications) {
        case .missing, .other: return
        case .older, .current: break
        }
        do { try layout.trash(applications.appendingPathComponent("\(app.name).app")) } catch { throw Failure.app(app.name) }
    }

    // Neither follows a link.
    private func type(_ url: URL) -> FileAttributeType? { (try? FileManager.default.attributesOfItem(atPath: url.path))?[.type] as? FileAttributeType }
    private func exists(_ url: URL) -> Bool { type(url) != nil }
    private func isFolder(_ url: URL) -> Bool { type(url) == .typeDirectory }
}
