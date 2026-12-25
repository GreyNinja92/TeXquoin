import Foundation

/// Where everything goes. Paths hang off `root`, so an install can be tried in an ordinary folder.
public struct Layout: Sendable, Equatable {
    public var root: URL
    public init(root: URL = URL(fileURLWithPath: "/")) { self.root = root.standardizedFileURL }

    public var isSystem: Bool { root.path == "/" }
    private func at(_ path: String) -> URL { isSystem ? URL(fileURLWithPath: "/" + path) : root.appendingPathComponent(path) }

    public var base: URL { at("usr/local/texquoin") }
    public func texRoot(_ year: Int) -> URL { base.appendingPathComponent(String(year)) }
    public func bin(_ year: Int) -> URL { texRoot(year).appendingPathComponent("bin/universal-darwin") }
    public var local: URL { base.appendingPathComponent("texmf-local") }
    public var receipt: URL { base.appendingPathComponent("receipt.json") }
    public var texbin: URL { at("Library/TeX/texbin") }
    public var distributions: URL { at("Library/TeX/Distributions") }
    public var defaultTeX: URL { distributions.appendingPathComponent(".DefaultTeX/Contents") }
    public var applications: URL { at("Applications") }

    // MARK: Steps that need an administrator
    //
    // These are short, fixed scripts that make and remove folders and links, and never delete
    // a folder with anything in it. Whatever is downloaded runs as the user, in the folder the
    // first script hands over, and TeX itself is moved to the Trash as the user.

    private static func quoted(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
    private var preamble: String {
        "#!/bin/sh\nset -eu\numask 022\nPATH=/usr/bin:/bin:/usr/sbin:/sbin\nR=\(Self.quoted(isSystem ? "" : root.path))\n"
    }

    /// Makes `/usr/local/texquoin` and gives it to the user.
    public func prepareScript(user: uid_t = getuid(), group: gid_t = getgid()) -> String {
        preamble + """
            B="$R/usr/local/texquoin"
            if [ -L "$B" ]; then echo "$B is a link, not a folder." >&2; exit 1; fi
            mkdir -p "$B"
            chown \(user):\(group) "$B"
            chmod 755 "$B"

            """
    }

    /// Registers this TeX with macOS's TeX folder and makes it the default, remembering the one before.
    public func activateScript(year: Int) -> String {
        preamble + """
            Y=\(year)
            D="$R/Library/TeX/Distributions"
            N="TeXquoin-$Y.texdist"
            C="$D/$N/Contents"
            U=../../../../../usr/local/texquoin
            if [ -e "$D/.DefaultTeX/Contents" ] && [ ! -L "$D/.DefaultTeX/Contents" ]; then
              echo "$D/.DefaultTeX/Contents isn't a link." >&2; exit 1
            fi
            mkdir -p "$D/.DefaultTeX" "$D/Programs" "$C/Programs" "$C/AllTexmf"
            ln -sfn "$U/$Y" "$C/Root"
            ln -sfn "$U/$Y/texmf-dist/doc" "$C/Doc"
            ln -sfn "$U/$Y/texmf-dist/doc/man" "$C/Man"
            ln -sfn "$U/$Y/texmf-dist/doc/info" "$C/Info"
            ln -sfn "$U/texmf-local" "$C/TexmfLocal"
            ln -sfn "$U/$Y/texmf-var" "$C/TexmfSysVar"
            ln -sfn "../$U/$Y/texmf-dist" "$C/AllTexmf/texmf-dist"
            ln -sfn "../$U/texmf-local" "$C/AllTexmf/texmf-local"
            ln -sfn "../$U/$Y/bin/universal-darwin" "$C/Programs/universal"
            for A in arm64 x86-64 texbin; do ln -sfn universal "$C/Programs/$A"; done
            OLD=$(readlink "$D/.DefaultTeX/Contents" || true)
            case "$OLD" in
              ""|../TeXquoin-*) ;;
              *) ln -sfn "$OLD" "$D/.DefaultTeX/BeforeTeXquoin" ;;
            esac
            ln -sfn "../$N/Contents" "$D/.DefaultTeX/Contents"
            link() { if [ ! -e "$2" ] && [ ! -L "$2" ]; then ln -s "$1" "$2"; fi; }
            link ../.DefaultTeX/Contents/Programs/texbin "$D/Programs/texbin"
            link Distributions/Programs/texbin "$R/Library/TeX/texbin"
            link Distributions/.DefaultTeX/Contents/Root "$R/Library/TeX/Root"
            link Distributions/.DefaultTeX/Contents/Doc "$R/Library/TeX/Documentation"
            link Distributions/.DefaultTeX/Contents/TexmfLocal "$R/Library/TeX/Local"
            mkdir -p "$R/etc/paths.d" "$R/etc/manpaths.d"
            if [ ! -e "$R/etc/paths.d/TeX" ]; then echo /Library/TeX/texbin > "$R/etc/paths.d/TeX"; fi
            if [ ! -e "$R/etc/manpaths.d/TeX" ]; then echo /Library/TeX/Distributions/.DefaultTeX/Contents/Man > "$R/etc/manpaths.d/TeX"; fi

            """
    }

    /// Takes TeXquoin's TeX out of macOS's TeX folder and goes back to the TeX that was the
    /// default before, if it's still there. Removes links one by one, and folders only if empty.
    public func deactivateScript(year: Int) -> String {
        preamble + """
            Y=\(year)
            D="$R/Library/TeX/Distributions"
            C="$D/TeXquoin-$Y.texdist/Contents"
            unlink_it() { if [ -L "$1" ]; then rm "$1"; fi; }
            if [ "$(readlink "$D/.DefaultTeX/Contents" || true)" = "../TeXquoin-$Y.texdist/Contents" ]; then
              OLD=$(readlink "$D/.DefaultTeX/BeforeTeXquoin" || true)
              if [ -n "$OLD" ] && [ -d "$D/.DefaultTeX/$OLD" ]; then
                ln -sfn "$OLD" "$D/.DefaultTeX/Contents"
              else
                unlink_it "$D/.DefaultTeX/Contents"
                for L in texbin Root Documentation Local; do
                  if [ ! -e "$R/Library/TeX/$L" ]; then unlink_it "$R/Library/TeX/$L"; fi
                done
                if [ "$(cat "$R/etc/paths.d/TeX" 2>/dev/null)" = /Library/TeX/texbin ]; then rm "$R/etc/paths.d/TeX"; fi
                if [ "$(cat "$R/etc/manpaths.d/TeX" 2>/dev/null)" = /Library/TeX/Distributions/.DefaultTeX/Contents/Man ]; then rm "$R/etc/manpaths.d/TeX"; fi
              fi
              unlink_it "$D/.DefaultTeX/BeforeTeXquoin"
            fi
            for L in Root Doc Man Info TexmfLocal TexmfSysVar AllTexmf/texmf-dist AllTexmf/texmf-local Programs/universal Programs/arm64 Programs/x86-64 Programs/texbin; do
              unlink_it "$C/$L"
            done
            for F in "$C/AllTexmf" "$C/Programs" "$C" "$D/TeXquoin-$Y.texdist"; do rmdir "$F" 2>/dev/null || true; done

            """
    }

    /// Takes away the folders TeXquoin's TeX leaves empty, for when nothing of it stays.
    public func tidyScript() -> String {
        preamble + """
            D="$R/Library/TeX/Distributions"
            if [ ! -L "$D/.DefaultTeX/Contents" ] && [ ! -e "$D/.DefaultTeX/Contents" ] && [ "$(readlink "$D/Programs/texbin" || true)" = ../.DefaultTeX/Contents/Programs/texbin ]; then
              rm "$D/Programs/texbin"
            fi
            for F in "$D/.DefaultTeX" "$D/Programs" "$D" "$R/Library/TeX" "$R/usr/local/texquoin"; do
              if [ ! -L "$F" ]; then rmdir "$F" 2>/dev/null || true; fi
            done

            """
    }

    /// Moves something to the Trash, or in a trial to a folder called Trash.
    public func trash(_ url: URL) throws {
        let fm = FileManager.default
        if isSystem { return try fm.trashItem(at: url, resultingItemURL: nil) }
        let folder = root.appendingPathComponent("Trash")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        var target = folder.appendingPathComponent(url.lastPathComponent)
        if fm.fileExists(atPath: target.path) { target = folder.appendingPathComponent("\(UUID().uuidString) \(url.lastPathComponent)") }
        try fm.moveItem(at: url, to: target)
    }

    /// Moves TeXquoin's TeX to the Trash. `texmf-local`, where people keep their own files, stays.
    public func trashTeX(year: Int) throws {
        guard (2000..<2100).contains(year) else { return }
        let fm = FileManager.default
        for url in [texRoot(year), receipt] where fm.fileExists(atPath: url.path) {
            try trash(url)
        }
    }
}

/// What TeXquoin installed, kept beside it.
public struct Receipt: Codable, Equatable, Sendable {
    public var year: Int
    public var plan: TeXPlan
    public var installed: Date
    public var updated: Date?

    public init(year: Int, plan: TeXPlan, installed: Date, updated: Date? = nil) {
        (self.year, self.plan, self.installed, self.updated) = (year, plan, installed, updated)
    }

    public static func read(_ layout: Layout) -> Receipt? {
        guard let data = try? Data(contentsOf: layout.receipt), let receipt = try? JSONDecoder().decode(Receipt.self, from: data),
              FileManager.default.isExecutableFile(atPath: layout.bin(receipt.year).appendingPathComponent("tlmgr").path) else { return nil }
        return receipt
    }

    public func write(_ layout: Layout) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: layout.receipt, options: .atomic)
    }
}

/// The TeX that `/Library/TeX/texbin` leads to now.
public struct ExistingTeX: Equatable, Sendable {
    public var root: URL
    public var year: Int?
    public var isTeXquoin: Bool
    public var title: String { "TeX Live" + (year.map { " \($0)" } ?? "") }

    public init(root: URL, year: Int?, isTeXquoin: Bool) { (self.root, self.year, self.isTeXquoin) = (root, year, isTeXquoin) }

    public static func find(_ layout: Layout) -> ExistingTeX? { find(layout, texbin: layout.texbin) }
    static func find(_ layout: Layout, texbin: URL) -> ExistingTeX? {
        let bin = texbin.resolvingSymlinksInPath()
        guard FileManager.default.isExecutableFile(atPath: bin.appendingPathComponent("pdflatex").path) else { return nil }
        let root = bin.deletingLastPathComponent().deletingLastPathComponent()
        let release = (try? String(contentsOf: root.appendingPathComponent("release-texlive.txt"), encoding: .utf8)) ?? ""
        return ExistingTeX(root: root, year: TeXInstaller.year(inRelease: release),
                           isTeXquoin: root.path.hasPrefix(layout.base.resolvingSymlinksInPath().path + "/"))
    }
}
