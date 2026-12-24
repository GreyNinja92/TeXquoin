import Foundation

/// How much of TeX Live to install.
public enum TeXSize: String, CaseIterable, Codable, Sendable, Identifiable {
    case small, everyday, full
    public var id: String { rawValue }

    public var title: String {
        switch self { case .small: "Small"; case .everyday: "Everyday"; case .full: "Everything" }
    }

    /// Rough sizes in megabytes, from TeX Live 2026's package database without documentation.
    public var downloadMB: Int { switch self { case .small: 330; case .everyday: 780; case .full: 1920 } }
    public var installedMB: Int { switch self { case .small: 950; case .everyday: 1900; case .full: 5400 } }
}

/// What to install: a size, plus the languages that aren't in it.
public struct TeXPlan: Equatable, Codable, Sendable {
    public var size: TeXSize
    /// Extra language collections, such as `collection-langcyrillic`.
    public var languages: [String]
    public var usesLetterPaper: Bool

    public init(size: TeXSize, languages: [String] = [], usesLetterPaper: Bool = false) {
        self.size = size
        self.languages = languages
        self.usesLetterPaper = usesLetterPaper
    }

    static let everydayCollections = [
        "basic", "latex", "latexrecommended", "latexextra", "fontsrecommended", "bibtexextra", "mathscience", "luatex", "xetex",
        "pictures", "binextra", "metapost", "fontutils", "plaingeneric", "langenglish", "langeuropean", "langgerman", "langfrench",
        "langspanish", "langitalian", "langportuguese", "langczechslovak", "langpolish",
    ].map { "collection-" + $0 }

    /// Languages with large font sets, added when the Mac is set to use them.
    static let languageCollections: [(codes: Set<String>, collection: String)] = [
        (["ru", "uk", "be", "bg", "sr", "mk"], "collection-langcyrillic"),
        (["el"], "collection-langgreek"),
        (["zh", "yue"], "collection-langchinese"),
        (["ja"], "collection-langjapanese"),
        (["ko"], "collection-langkorean"),
        (["ar", "fa", "ur"], "collection-langarabic"),
        (["he", "hi", "bn", "ta", "te", "mr", "gu", "pa", "ml", "kn", "th", "vi", "am", "hy", "ka", "id"], "collection-langother"),
    ]

    /// The language collections to add for the Mac's preferred languages.
    public static func languages(for preferred: [String]) -> [String] {
        let codes = Set(preferred.compactMap { Locale(identifier: $0).language.languageCode?.identifier })
        return languageCollections.filter { !$0.codes.isDisjoint(with: codes) }.map(\.collection)
    }

    /// Packages that matter to many documents but sit in collections too large to take whole:
    /// journal classes, and what the three apps call.
    public var extraPackages: [String] {
        switch size {
        case .full: []
        case .everyday: ["ieeetran", "acmart", "elsarticle", "revtex", "llncs", "newtx", "libertine", "inconsolata"]
        case .small: ["latexmk", "biber", "biblatex", "dvisvgm", "pdfcrop", "preview", "standalone", "texcount", "cleveref", "enumitem", "siunitx", "ieeetran", "elsarticle"]
        }
    }

    /// The answers `install-tl` would otherwise ask for.
    public func profile(_ layout: Layout, year: Int) -> String {
        let root = layout.texRoot(year).path
        var lines = [
            "TEXDIR \(root)",
            "TEXMFSYSCONFIG \(root)/texmf-config",
            "TEXMFSYSVAR \(root)/texmf-var",
            "TEXMFLOCAL \(layout.local.path)",
            "TEXMFHOME ~/Library/texmf",
            "TEXMFCONFIG ~/Library/texsuite/\(year)/texmf-config",
            "TEXMFVAR ~/Library/texsuite/\(year)/texmf-var",
            "binary_universal-darwin 1",
            "instopt_adjustpath 0",
            "instopt_adjustrepo 1",
            "instopt_letter \(usesLetterPaper ? 1 : 0)",
            "tlpdbopt_autobackup 1",
            "tlpdbopt_install_docfiles 0",
            "tlpdbopt_install_srcfiles 0",
        ]
        switch size {
        case .full: lines.insert("selected_scheme scheme-full", at: 0)
        case .small:
            lines.insert("selected_scheme scheme-small", at: 0)
        case .everyday:
            lines.insert("selected_scheme scheme-custom", at: 0)
            lines += (Self.everydayCollections + languages).map { "\($0) 1" }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Everything to add with `tlmgr` after the installer has run.
    public var additions: [String] { size == .small ? extraPackages + languages : extraPackages }
}

/// One line of progress from `install-tl` or `tlmgr`.
public struct TeXProgress: Equatable, Sendable {
    public var index: Int
    public var total: Int
    public var package: String
    public var kilobytes: Int
    public var remaining: Duration?

    /// Reads `Installing [0123/3512, time/total: 01:20/34:11]: amsmath [34k]` and
    /// `[ 3/12, 00:01/00:09] install: amsmath [34k]`.
    public init?(_ line: String) {
        let long = /^Installing \[\s*(\d+)\/(\d+), time\/total: ([\d:?-]+)\/([\d:?-]+)\]: (\S+) \[(\d+)k\]/
        let short = /^\[\s*(\d+)\/(\d+), ([\d:?-]+)\/([\d:?-]+)\] [\w -]+: (\S+)(?: \[(\d+)k\])?/
        func seconds(_ s: Substring) -> Int? {
            let parts = s.split(separator: ":").map { Int($0) }
            guard !parts.isEmpty, !parts.contains(nil) else { return nil }
            return parts.reduce(0) { $0 * 60 + $1! }
        }
        let elapsed, whole: Substring
        if let m = line.firstMatch(of: long) {
            (index, total, package, kilobytes) = (Int(m.1)!, Int(m.2)!, String(m.5), Int(m.6)!)
            (elapsed, whole) = (m.3, m.4)
        } else if let m = line.firstMatch(of: short) {
            (index, total, package, kilobytes) = (Int(m.1)!, Int(m.2)!, String(m.5), m.6.flatMap { Int($0) } ?? 0)
            (elapsed, whole) = (m.3, m.4)
        } else {
            return nil
        }
        if let a = seconds(elapsed), let b = seconds(whole), b > a { remaining = .seconds(b - a) }
    }
}
