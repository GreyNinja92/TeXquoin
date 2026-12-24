import CryptoKit
import Foundation
import Security

/// Just enough of OpenPGP (RFC 4880) to check TeX Live's detached RSA signatures, so that a Mac
/// without `gpg` doesn't install unverified packages.
public enum OpenPGP {
    public enum Failure: Error, Equatable, LocalizedError {
        case malformed(String)
        case unsupported(String)
        case unknownKey(String)
        case badSignature

        public var errorDescription: String? {
            switch self {
            case .malformed(let what): "The signature couldn’t be read (\(what))."
            case .unsupported(let what): "The signature uses \(what), which TeXsuite can’t check."
            case .unknownKey(let id): "The file is signed with a key TeXsuite doesn’t know (\(id))."
            case .badSignature: "The signature doesn’t match the file."
            }
        }
    }

    public struct Key: Sendable {
        public let fingerprint: String
        public var id: String { String(fingerprint.suffix(16)) }
        let modulus: Data
        let exponent: Data
    }

    // MARK: Reading

    struct Packet { var tag: Int; var body: Data }

    /// The bytes inside `-----BEGIN PGP …-----`, or the data itself when it isn't armoured.
    static func dearmored(_ data: Data) throws -> Data {
        guard let text = String(data: data, encoding: .utf8), text.contains("-----BEGIN PGP") else { return data }
        var base64 = ""
        var inBody = false
        for line in text.replacingOccurrences(of: "\r", with: "").split(separator: "\n", omittingEmptySubsequences: false) {
            if line.hasPrefix("-----BEGIN PGP") { inBody = false; base64 = ""; continue }
            if line.hasPrefix("-----END PGP") { break }
            if !inBody { if line.trimmingCharacters(in: .whitespaces).isEmpty { inBody = true }; continue }
            if line.hasPrefix("=") { continue }          // the armour's own checksum
            base64 += line
        }
        guard let bytes = Data(base64Encoded: base64), !bytes.isEmpty else { throw Failure.malformed("bad armour") }
        return bytes
    }

    static func packets(_ data: Data) throws -> [Packet] {
        let bytes = [UInt8](data)
        var i = 0
        var result: [Packet] = []
        func need(_ n: Int) throws { if i + n > bytes.count { throw Failure.malformed("cut short") } }
        func number(_ n: Int) throws -> Int {
            try need(n)
            defer { i += n }
            return bytes[i..<i + n].reduce(0) { $0 << 8 | Int($1) }
        }
        while i < bytes.count {
            let header = bytes[i]
            guard header & 0x80 != 0 else { throw Failure.malformed("not a packet") }
            i += 1
            let tag: Int, length: Int
            if header & 0x40 != 0 {
                tag = Int(header & 0x3F)
                let first = try number(1)
                switch first {
                case 0..<192: length = first
                case 192..<224: length = (first - 192) << 8 + (try number(1)) + 192
                case 255: length = try number(4)
                default: throw Failure.unsupported("partial packets")
                }
            } else {
                tag = Int(header >> 2 & 0x0F)
                guard header & 3 != 3 else { throw Failure.unsupported("packets of unknown length") }
                length = try number(1 << Int(header & 3))
            }
            try need(length)
            result.append(Packet(tag: tag, body: Data(bytes[i..<i + length])))
            i += length
        }
        return result
    }

    /// A multiprecision integer: a bit count, then the bytes.
    static func integer(_ body: [UInt8], at i: inout Int) throws -> Data {
        guard i + 2 <= body.count else { throw Failure.malformed("cut short") }
        let count = ((Int(body[i]) << 8 | Int(body[i + 1])) + 7) / 8
        i += 2
        guard i + count <= body.count else { throw Failure.malformed("cut short") }
        defer { i += count }
        return Data(body[i..<i + count])
    }

    /// The RSA keys and subkeys in a public key file.
    public static func keys(in data: Data) throws -> [Key] {
        try packets(try dearmored(data)).compactMap { packet in
            guard packet.tag == 6 || packet.tag == 14 else { return nil }
            let body = [UInt8](packet.body)
            guard body.count > 6, body[0] == 4, [1, 3].contains(body[5]) else { return nil }
            var i = 6
            let n = try integer(body, at: &i), e = try integer(body, at: &i)
            var hashed = Data([0x99, UInt8(body.count >> 8 & 0xFF), UInt8(body.count & 0xFF)])
            hashed.append(contentsOf: body)
            let print = Insecure.SHA1.hash(data: hashed).map { String(format: "%02X", $0) }.joined()
            return Key(fingerprint: print, modulus: n, exponent: e)
        }
    }

    // MARK: Checking

    /// Checks a detached signature and returns the key that made it.
    @discardableResult
    public static func verify(_ file: Data, signature: Data, keys: [Key]) throws -> Key {
        let signatures = try packets(try dearmored(signature)).filter { $0.tag == 2 }
        guard !signatures.isEmpty else { throw Failure.malformed("no signature") }
        var failure: Error = Failure.badSignature
        for packet in signatures {
            do { return try verify(file, packet: [UInt8](packet.body), keys: keys) } catch { failure = error }
        }
        throw failure
    }

    private static func verify(_ file: Data, packet body: [UInt8], keys: [Key]) throws -> Key {
        guard body.count > 6 else { throw Failure.malformed("cut short") }
        guard body[0] == 4 else { throw Failure.unsupported("signature version \(body[0])") }
        guard body[1] <= 1 else { throw Failure.unsupported("signature type \(body[1])") }     // 0: binary, 1: text
        guard [1, 3].contains(body[2]) else { throw Failure.unsupported("key algorithm \(body[2])") }
        let algorithm: SecKeyAlgorithm
        switch body[3] {
        case 8: algorithm = .rsaSignatureMessagePKCS1v15SHA256
        case 9: algorithm = .rsaSignatureMessagePKCS1v15SHA384
        case 10: algorithm = .rsaSignatureMessagePKCS1v15SHA512
        default: throw Failure.unsupported("hash algorithm \(body[3])")
        }
        let hashedEnd = 6 + (Int(body[4]) << 8 | Int(body[5]))
        guard hashedEnd + 2 <= body.count else { throw Failure.malformed("cut short") }
        let unhashedEnd = hashedEnd + 2 + (Int(body[hashedEnd]) << 8 | Int(body[hashedEnd + 1]))
        guard unhashedEnd + 2 <= body.count else { throw Failure.malformed("cut short") }

        // Which key: only a hint, so it may come from the part that isn't signed.
        let issuer = issuer(in: Array(body[6..<hashedEnd])) ?? issuer(in: Array(body[hashedEnd + 2..<unhashedEnd]))
        guard let issuer else { throw Failure.malformed("no key id") }
        guard let key = keys.first(where: { $0.id == issuer }) else { throw Failure.unknownKey(issuer) }

        var i = unhashedEnd + 2        // past the two check bytes
        var value = try integer(body, at: &i)
        if value.count < key.modulus.count { value = Data(count: key.modulus.count - value.count) + value }

        var message = body[1] == 1 ? withCRLF(file) : file
        message.append(contentsOf: body[0..<hashedEnd])
        message.append(contentsOf: [4, 0xFF])
        withUnsafeBytes(of: UInt32(hashedEnd).bigEndian) { message.append(contentsOf: $0) }

        let attributes = [kSecAttrKeyType: kSecAttrKeyTypeRSA, kSecAttrKeyClass: kSecAttrKeyClassPublic] as CFDictionary
        guard let secKey = SecKeyCreateWithData(der(key) as CFData, attributes, nil) else { throw Failure.malformed("bad key") }
        guard SecKeyVerifySignature(secKey, algorithm, message as CFData, value as CFData, nil) else { throw Failure.badSignature }
        return key
    }

    /// Text signatures are made over the text with network line endings.
    private static func withCRLF(_ text: Data) -> Data {
        var result = Data(capacity: text.count + 16)
        var previous: UInt8 = 0
        for byte in text {
            if byte == 10 && previous != 13 { result.append(13) }
            result.append(byte)
            previous = byte
        }
        return result
    }

    private static func issuer(in subpackets: [UInt8]) -> String? {
        var i = 0
        var found: String?
        while i < subpackets.count {
            var length = Int(subpackets[i])
            i += 1
            if length == 255 {
                guard i + 4 <= subpackets.count else { return found }
                length = subpackets[i..<i + 4].reduce(0) { $0 << 8 | Int($1) }
                i += 4
            } else if length >= 192 {
                guard i < subpackets.count else { return found }
                length = (length - 192) << 8 + Int(subpackets[i]) + 192
                i += 1
            }
            guard length > 0, i + length <= subpackets.count else { return found }
            let type = subpackets[i] & 0x7F
            let hex = subpackets[i + 1..<i + length].map { String(format: "%02X", $0) }.joined()
            if type == 33 { return String(hex.suffix(16)) }      // issuer fingerprint
            if type == 16 { found = hex }                        // issuer key id
            i += length
        }
        return found
    }

    /// The key as the PKCS #1 structure Security reads.
    private static func der(_ key: Key) -> Data {
        func wrap(_ tag: UInt8, _ content: Data) -> Data {
            var length = Data()
            if content.count < 128 {
                length.append(UInt8(content.count))
            } else {
                let bytes = withUnsafeBytes(of: UInt32(content.count).bigEndian) { Data($0) }.drop { $0 == 0 }
                length.append(0x80 | UInt8(bytes.count))
                length.append(bytes)
            }
            return Data([tag]) + length + content
        }
        func integer(_ value: Data) -> Data { wrap(2, (value.first ?? 0) & 0x80 != 0 ? Data([0]) + value : value) }
        return wrap(0x30, integer(key.modulus) + integer(key.exponent))
    }
}

/// TeX Live's signing keys, and the stand-in for `gpg` that TeX Live's own scripts call.
public enum TeXLiveSignature {
    /// The key's fingerprint as published on tug.org/texlive/verify.html.
    public static let fingerprint = "C78B82D8C79512F79CC0D7C80D5E5D9106BAB6BC"

    public static func keys() throws -> [OpenPGP.Key] {
        guard let url = Bundle.module.url(forResource: "texlive", withExtension: "asc") else { throw OpenPGP.Failure.malformed("no key file") }
        let keys = try OpenPGP.keys(in: Data(contentsOf: url))
        guard keys.first?.fingerprint == fingerprint else { throw OpenPGP.Failure.malformed("unexpected key file") }
        return keys
    }

    /// Checks a `.sha512` file against its signature, and `file` against the checksum in it.
    public static func check(_ file: Data, checksum: Data, signature: Data) throws {
        try OpenPGP.verify(checksum, signature: signature, keys: keys())
        let expected = String(decoding: checksum, as: UTF8.self).prefix { !$0.isWhitespace }.lowercased()
        let actual = SHA512.hash(data: file).map { String(format: "%02x", $0) }.joined()
        guard expected == actual else { throw OpenPGP.Failure.badSignature }
    }

    public static let logVariable = "TEXSUITE_VERIFIED_LOG"

    /// Answers the two ways TeX Live's Perl modules call `gpg`: `--version`, and
    /// `… --status-file <file> --verify <signature> <file>`. Returns the exit status.
    /// Every file that passes is noted in the log, so a run that checked nothing is noticed.
    public static func runAsGPG(_ arguments: [String], environment: [String: String] = ProcessInfo.processInfo.environment) -> Int32 {
        if arguments.contains("--version") { print("gpg (TeXsuite signature check) 1.0"); return 0 }
        guard let v = arguments.firstIndex(of: "--verify"), v + 2 < arguments.count else { return 2 }
        let signature = URL(fileURLWithPath: arguments[v + 1]), file = URL(fileURLWithPath: arguments[v + 2])
        var status = "[GNUPG:] ERRSIG\n"
        var result: Int32 = 1
        do {
            let contents = try Data(contentsOf: file)
            let key = try OpenPGP.verify(contents, signature: Data(contentsOf: signature), keys: keys())
            status = "[GNUPG:] GOODSIG \(key.id) TeX Live Distribution\n[GNUPG:] VALIDSIG \(key.fingerprint)\n"
            result = 0
            if let log = environment[logVariable] {
                let line = String(decoding: contents, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
                let old = (try? Data(contentsOf: URL(fileURLWithPath: log))) ?? Data()
                try (old + Data(line.utf8)).write(to: URL(fileURLWithPath: log), options: .atomic)
            }
        } catch {
            // Deliberately not NO_PUBKEY: TeX Live carries on after that, and stops after this.
            print("TeXsuite: \(error.localizedDescription)")
            result = 1
        }
        if let s = arguments.firstIndex(of: "--status-file"), s + 1 < arguments.count {
            try? Data(status.utf8).write(to: URL(fileURLWithPath: arguments[s + 1]))
        }
        return result
    }
}
