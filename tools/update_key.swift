// Release tool, never linked into Zonu. Only Leonard's separately signed build can open a keychain.
// See docs/update-keys.md for the one-time setup and for recovery.
import CryptoKit
import Foundation

typealias Secret = Curve25519.Signing.PrivateKey
typealias Public = Curve25519.Signing.PublicKey
let domain = Data("zonu update feed 1\n".utf8)
let prefix = Data("zonu-1 ".utf8)
let maximum = 65_536
let header = prefix.count + 88 + 1   // a 64-byte signature, Base64, then LF

struct Problem: Error {
    let message: String
    init(_ message: String) { self.message = message }
}

func read(_ path: String, limit: Int) throws -> Data {
    let file = try FileHandle(forReadingFrom: URL(filePath: path))
    defer { try? file.close() }
    var status = stat()
    guard fstat(file.fileDescriptor, &status) == 0, status.st_mode & S_IFMT == S_IFREG,
          (1...limit).contains(Int(status.st_size)), let data = try file.read(upToCount: limit + 1),
          data.count == status.st_size else { throw Problem("Missing, oversized or incomplete input.") }
    return data
}

func decode(_ bytes: Data, count: Int) throws -> Data {
    guard let data = Data(base64Encoded: bytes), data.count == count, data.base64EncodedData() == bytes
    else { throw Problem("Expected standard Base64.") }
    return data
}

func pins(_ path: String) throws -> [Public] {
    var bytes = try read(path, limit: 90)
    if bytes.last == 10 { bytes.removeLast() }
    let lines = bytes.split(separator: 10, omittingEmptySubsequences: false)
    guard lines.count == 2, lines[0] != lines[1] else { throw Problem("Expected two different public keys.") }
    return try lines.map { try Public(rawRepresentation: decode($0, count: 32)) }
}

func verify(_ keys: [Public], _ feed: Data) throws {
    guard feed.count > header, feed.count <= maximum, feed.starts(with: prefix), feed[header - 1] == 10
    else { throw Problem("Invalid feed header.") }
    let signature = try decode(feed[prefix.count..<(header - 1)], count: 64)
    let message = domain + feed.dropFirst(header)
    guard keys.contains(where: { $0.isValidSignature(signature, for: message) })
    else { throw Problem("Neither public key verifies this feed.") }
}

func writeFeed(_ key: Secret, _ pin: Public, _ body: Data, _ path: String) throws {
    guard key.publicKey.rawRepresentation == pin.rawRepresentation else { throw Problem("Wrong signing key.") }
    let signature = try key.signature(for: domain + body)
    let feed = prefix + signature.base64EncodedData() + Data([10]) + body
    try verify([pin], feed)
    try feed.write(to: URL(filePath: path), options: .withoutOverwriting)
}

// Describe the very bytes writeFeed will sign. Only the channel, version, build
// and digest may reach the system prompt. Never display free text from a payload.
func signingReason(_ channel: String, _ body: Data) throws -> String {
    guard ["stable", "nightly"].contains(channel),
          let obj = try JSONSerialization.jsonObject(with: body) as? [String: Any],
          obj["channel"] as? String == channel, obj["schema"] as? Int == 1,
          obj["id"] as? String == (channel == "stable" ? "nu.zo.app" : "nu.zo.app.nightly")
    else { throw Problem("Wrong feed for this channel.") }
    let action = "Sign Zonu \(channel)"
    if obj["offer"] is NSNull { return "\(action) with no update offer" }
    guard let offer = obj["offer"] as? [String: Any], let version = offer["version"] as? String,
          version.wholeMatch(of: #/[0-9]+\.[0-9]+\.[0-9]+(-nightly\.[0-9]{8}(\.[0-9]+)?\+[0-9a-f]{7,40})?/#) != nil,
          let build = offer["build"] as? Int32, build > 0,
          let digest = offer["sha256"] as? String, digest.wholeMatch(of: #/[0-9a-f]{64}/#) != nil
    else { throw Problem("Invalid update offer.") }
    return "\(action) \(version) (build \(build), SHA-256 \(digest.prefix(12))…)"
}

#if SIGNER
import Security
import LocalAuthentication

let identifier = "nu.zo.update-key"

// A Swift interpreter, ad hoc build or debug build must never be able to make a signing key.
func requireSigner() throws -> String {
    let rule = "identifier \"\(identifier)\" and anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists"
    var code: SecCode?, binary: SecStaticCode?, requirement: SecRequirement?, dictionary: CFDictionary?
    guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
          SecRequirementCreateWithString(rule as CFString, [], &requirement) == errSecSuccess, let requirement,
          SecCodeCheckValidity(code, [], requirement) == errSecSuccess,
          SecCodeCopyStaticCode(code, [], &binary) == errSecSuccess, let binary,
          SecStaticCodeCheckValidity(binary, [], requirement) == errSecSuccess,
          SecCodeCopySigningInformation(binary, SecCSFlags(rawValue: kSecCSSigningInformation), &dictionary) == errSecSuccess,
          let info = dictionary as? [String: Any], let team = info[kSecCodeInfoTeamIdentifier as String] as? String,
          !team.isEmpty, info[kSecCodeInfoTimestamp as String] != nil,
          let flags = info[kSecCodeInfoFlags as String] as? UInt32, flags & SecCodeSignatureFlags.runtime.rawValue != 0,
          let rights = info[kSecCodeInfoEntitlementsDict as String] as? [String: String],
          rights["com.apple.application-identifier"] == "\(team).\(identifier)",
          rights["com.apple.developer.team-identifier"] == team, rights.count == 2
    else { throw Problem("Use the reviewed, signed Zonu Update Key app.") }
    return "\(team).\(identifier)"
}

func check(_ status: OSStatus) throws {
    if status != errSecSuccess { throw Problem("Keychain operation failed (\(status)).") }
}

// A mounted, local, external encrypted volume with a dedicated file keychain.
// Data Protection keychains cannot be moved to another Mac.
func withBackup<T>(_ mount: String, _ operation: (SecKeychain) throws -> T) throws -> T {
    let volume = URL(filePath: mount).resolvingSymlinksInPath()
    let properties = try volume.resourceValues(forKeys: [.volumeURLKey, .volumeIsEncryptedKey, .volumeIsInternalKey, .volumeIsLocalKey])
    let path = volume.appending(path: "Zonu.keychain-db").path
    var status = stat()
    guard volume.path == properties.volume?.path, volume.deletingLastPathComponent().path == "/Volumes",
          properties.volumeIsEncrypted == true, properties.volumeIsInternal == false, properties.volumeIsLocal == true,
          lstat(path, &status) == 0, status.st_mode & S_IFMT == S_IFREG, status.st_nlink == 1
    else { throw Problem("Use the root of an encrypted external volume with Zonu.keychain-db.") }
    var reference: SecKeychain?
    try check(SecKeychainOpen(path, &reference))
    guard let chain = reference else { throw Problem("Missing backup keychain.") }
    var buffer = [CChar](repeating: 0, count: Int(PATH_MAX))
    var length = UInt32(buffer.count)
    try check(SecKeychainGetPath(chain, &length, &buffer))
    guard String(cString: buffer) == path else { throw Problem("Unexpected keychain path.") }
    try check(SecKeychainLock(chain))
    try check(SecKeychainUnlock(chain, 0, nil, false))
    do {
        let result = try operation(chain)
        try check(SecKeychainLock(chain))
        return result
    } catch {
        _ = SecKeychainLock(chain)
        throw error
    }
}

struct Item {
    let group: String
    let channel: String

    func query(recovery: Bool, backup: SecKeychain?, adding: Bool) -> [String: Any] {
        var fields: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: identifier + "." + channel,
            kSecAttrAccount as String: recovery ? "recovery" : "primary"
        ]
        if let chain = backup {
            if adding { fields[kSecUseKeychain as String] = chain }
            else { fields[kSecMatchSearchList as String] = [chain] }
        } else {
            fields[kSecUseDataProtectionKeychain as String] = true
            fields[kSecAttrSynchronizable as String] = false
            fields[kSecAttrAccessGroup as String] = group
        }
        return fields
    }

    func add(_ key: Secret, backup: SecKeychain? = nil, recovery: Bool = false) throws {
        let label = "Zonu \(channel) \(recovery ? "recovery" : "primary") update key"
        var fields = query(recovery: recovery, backup: backup, adding: true)
        fields[kSecAttrLabel as String] = label
        if backup != nil {
            var access: SecAccess?
            // No trusted applications. Ask even when the signer reads its own backup.
            try check(SecAccessCreate(label as CFString, [] as CFArray, &access))
            guard let access else { throw Problem("Could not restrict the backup.") }
            fields[kSecAttrAccess as String] = access
        } else {
            guard let acl = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, .userPresence, nil)
            else { throw Problem("Could not require user presence.") }
            fields[kSecAttrAccessControl as String] = acl
        }
        var bytes = key.rawRepresentation
        defer { fields.removeValue(forKey: kSecValueData as String); bytes.resetBytes(in: 0..<bytes.count) }
        fields[kSecValueData as String] = bytes
        try check(SecItemAdd(fields as CFDictionary, nil))  // never replace an existing key
    }

    func get(_ purpose: String, backup: SecKeychain? = nil, recovery: Bool = false) throws -> Secret {
        var fields = query(recovery: recovery, backup: backup, adding: false)
        fields[kSecReturnData as String] = true
        let context = LAContext()
        defer { context.invalidate() }
        if backup == nil {
            context.localizedReason = purpose
            fields[kSecUseAuthenticationContext as String] = context
        }
        var result: CFTypeRef?
        try check(SecItemCopyMatching(fields as CFDictionary, &result))
        guard var bytes = result as? Data else { throw Problem("Unreadable key.") }
        result = nil
        defer { bytes.resetBytes(in: 0..<bytes.count) }
        return try Secret(rawRepresentation: bytes)
    }
}

func challenge(_ key: Secret, _ pin: Public) throws {
    let message = Data("Zonu backup test \(UUID().uuidString)".utf8)
    guard pin.isValidSignature(try key.signature(for: message), for: message) else { throw Problem("Backup does not match the public keys.") }
}

func ceremony(_ args: [String]) async throws {
    if args == ["check-signer"] { _ = try requireSigner(); return }
    guard args.count >= 2, ["stable", "nightly"].contains(args[1]) else { throw Problem("Expected stable or nightly.") }
    let item = Item(group: try requireSigner(), channel: args[1])
    switch (args[0], args.count) {
    case ("create", 2):
        let key = Secret()
        try item.add(key)
        print(key.publicKey.rawRepresentation.base64EncodedString())
    case ("public", 2):
        print(try item.get("Read the public key for Zonu \(item.channel)").publicKey.rawRepresentation.base64EncodedString())
    case ("create-recovery", 3), ("public-recovery", 3):
        let pin = try withBackup(args[2]) { chain in
            if args[0] == "public-recovery" { return try item.get("", backup: chain, recovery: true).publicKey }
            let key = Secret()
            try item.add(key, backup: chain, recovery: true)
            return key.publicKey
        }
        print(pin.rawRepresentation.base64EncodedString())
    case ("backup", 3):
        try withBackup(args[2]) { chain in try item.add(item.get("Back up the signing key for Zonu \(item.channel)"), backup: chain) }
    case ("test-backup", 4), ("test-recovery", 4), ("restore", 4):
        let keys = try pins(args[3])
        try withBackup(args[2]) { chain in
            let recovery = args[0] == "test-recovery"
            let key = try item.get("", backup: chain, recovery: recovery)
            try challenge(key, keys[recovery ? 1 : 0])
            if args[0] == "restore" { try item.add(key) }
        }
    case ("sign", 5), ("sign-recovery", 6):
        let keys = try pins(args[2])
        let body = try read(args[3], limit: maximum - header)
        let reason = try signingReason(item.channel, body)
        if args[0] == "sign" {
            try writeFeed(item.get(reason), keys[0], body, args[4])
        } else {
            // A file keychain's unlock dialog cannot display a custom reason.
            let context = LAContext()
            defer { context.invalidate() }
            guard try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason + " using recovery")
            else { throw Problem("Recovery signing cancelled.") }
            try withBackup(args[5]) { chain in
                try writeFeed(item.get("", backup: chain, recovery: true), keys[1], body, args[4])
            }
        }
    default: throw Problem("Unknown signing command. See docs/update-keys.md.")
    }
}
#endif

do {
    let args = Array(CommandLine.arguments.dropFirst())
    switch (args.first, args.count) {
    case ("keys", 2): _ = try pins(args[1])
    case ("verify", 3): try verify(pins(args[1]), read(args[2], limit: maximum))
    case ("summary", 3): print(try signingReason(args[1], read(args[2], limit: maximum - header)))
    case ("trial", 4):
        let body = try read(args[1], limit: maximum - header)
        let key = Secret()
        let pair = [key.publicKey, Secret().publicKey].map { $0.rawRepresentation.base64EncodedString() }
        try Data((pair.joined(separator: "\n") + "\n").utf8).write(to: URL(filePath: args[2]), options: .withoutOverwriting)
        try writeFeed(key, key.publicKey, body, args[3])
    default:
        #if SIGNER
        try await ceremony(args)
        #else
        throw Problem("Expected keys KEYS, verify KEYS FEED, summary CHANNEL PAYLOAD or trial PAYLOAD KEYS FEED.")
        #endif
    }
} catch {
    // Never dump an exception or an arbitrary input, even on Keychain errors.
    let reason = (error as? Problem)?.message ?? "Could not read, process or write the update."
    FileHandle.standardError.write(Data((reason + "\n").utf8))
    exit(1)
}
