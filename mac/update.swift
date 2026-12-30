// Loaded only when Blood asks for an update. Only this library needs Swift and CryptoKit.
import AppKit
import AppleArchive
import CryptoKit
import Security
import Synchronization
import System

private let stopped = Atomic<Bool>(false)
private var cancelled: Bool { stopped.load(ordering: .acquiring) }
@c(up_stop) public func stop() { stopped.store(true, ordering: .releasing) }
// The worker resets cancellation only when it takes a new request.
@c(up_reset) public func reset() { stopped.store(false, ordering: .releasing) }

private func string(_ p: UnsafePointer<UInt8>, _ n: Int) -> String {
    String(decoding: UnsafeBufferPointer(start: p, count: n), as: UTF8.self)
}

// URL can shorten /private/tmp to /tmp. Use the same canonical spelling as the launch-time identity.
private func canonical(_ url: URL) -> String? {
    guard let path = realpath(url.path, nil) else { return nil }
    defer { free(path) }
    return String(validatingCString: path)
}

@c(up_me) public func me(_ which: UInt32, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> Int32 {
    let v = ProcessInfo.processInfo.operatingSystemVersion
    let text = which == 0 ? (canonical(Bundle.main.bundleURL) ?? "") : "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    guard text.utf8.count <= room else { return -1 }
    for (i, b) in text.utf8.enumerated() { out[i] = b }
    return Int32(text.utf8.count)
}

// Leave room for a save, including while extracting.
private func enough(_ disk: statfs, _ bytes: Int64) -> Bool {
    guard disk.f_bsize > 0, (0...256 << 20).contains(bytes) else { return false }
    return disk.f_bavail > UInt64(bytes + (200 << 20)) / UInt64(disk.f_bsize)
}

/// 1 image or translocation, 2 permission, 3 unsupported, 4 another volume, 5 low space.
@c(up_place) public func place(_ app: UnsafePointer<UInt8>, _ n: Int, _ folder: UnsafePointer<UInt8>, _ m: Int, _ room: Int64) -> Int32 {
    let app = string(app, n), folder = string(folder, m), parent = (app as NSString).deletingLastPathComponent
    var a = statfs(), b = statfs()
    guard statfs(app, &a) == 0, statfs(folder, &b) == 0 else { return 2 }
    if a.f_flags & UInt32(MNT_RDONLY) != 0 || app.contains("/AppTranslocation/") { return 1 }
    guard [parent, app, folder].allSatisfy({ access($0, W_OK | X_OK) == 0 }) else { return 2 }
    guard a.f_fsid.val.0 == b.f_fsid.val.0, a.f_fsid.val.1 == b.f_fsid.val.1 else { return 4 }
    guard a.f_flags & UInt32(MNT_LOCAL) != 0,
          (try? URL(filePath: app).resourceValues(forKeys: [.volumeSupportsSwapRenamingKey]))?.volumeSupportsSwapRenaming == true else { return 3 }
    return enough(b, room) ? 0 : 5
}

// URLSession serializes the delegate calls. A late callback after cancel can only touch this private
// buffer. No callback ever holds a file descriptor or a pointer into the calling program.
private final class Loader: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    let done = DispatchSemaphore(value: 0), most: Int
    var bytes = Data(), code: Int64 = 0
    init(_ limit: Int) { most = limit }

    // Keep the system's TLS verification. Never provide a client certificate or credentials.
    func urlSession(_ s: URLSession, didReceive challenge: URLAuthenticationChallenge) async
        -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust
            ? (.performDefaultHandling, nil) : (.cancelAuthenticationChallenge, nil)
    }
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge) async
        -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        await urlSession(s, didReceive: challenge)
    }
    func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest: URLRequest) async -> URLRequest? { nil }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse) async -> URLSession.ResponseDisposition {
        guard (r as? HTTPURLResponse)?.statusCode == 200 else { code = -2; return .cancel }
        guard r.expectedContentLength <= most else { code = -3; return .cancel }
        return .allow
    }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard code == 0 else { return }
        guard data.count <= most - bytes.count else { code = -3; dataTask.cancel(); return }
        bytes.append(data)
    }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if error != nil && code == 0 { code = -1 }
        done.signal()
    }
}

/// Blood supplies either the feed limit or the exact signed archive size.
@c(up_get) public func get(_ address: UnsafePointer<UInt8>, _ n: Int, _ out: UnsafeMutablePointer<UInt8>, _ limit: Int, _ manual: UInt32) -> Int64 {
    guard let url = URL(string: string(address, n)), (1...32 << 20).contains(limit) else { return -6 }
    guard url.scheme == "https", url.host() == "zo.nu", url.port == nil, url.user == nil, url.password == nil,
          url.query == nil, url.fragment == nil else { return -6 }
    if cancelled { return -5 }
    let c = URLSessionConfiguration.ephemeral
    c.urlCache = nil
    c.httpCookieStorage = nil
    c.urlCredentialStorage = nil
    c.httpShouldSetCookies = false
    c.allowsConstrainedNetworkAccess = manual != 0
    c.httpAdditionalHeaders = ["User-Agent": "Zonu", "Accept": "*/*", "Accept-Language": "en", "Accept-Encoding": "identity"]
    c.timeoutIntervalForRequest = 30
    c.timeoutIntervalForResource = 3600
    c.networkServiceType = .background
    let loader = Loader(limit), session = URLSession(configuration: c, delegate: loader, delegateQueue: nil)
    let task = session.dataTask(with: url)
    task.resume()
    while loader.done.wait(timeout: .now() + 0.02) == .timedOut {
        if cancelled { session.invalidateAndCancel(); return -5 }
    }
    session.finishTasksAndInvalidate()
    guard !cancelled else { return -5 }
    guard loader.code == 0 else { return loader.code }
    loader.bytes.copyBytes(to: out, count: loader.bytes.count)
    return Int64(loader.bytes.count)
}

@c(up_signed) public func signed(_ key: UnsafePointer<UInt8>, _ k: Int, _ sig: UnsafePointer<UInt8>, _ s: Int,
                                 _ text: UnsafePointer<UInt8>, _ n: Int) -> UInt32 {
    guard k == 32, s == 64, let key = try? Curve25519.Signing.PublicKey(rawRepresentation: Data(bytes: key, count: k)) else { return 0 }
    return key.isValidSignature(Data(bytes: sig, count: s), for: Data(bytes: text, count: n)) ? 1 : 0
}

// Only a forward reader. The decoder sees the same immutable snapshot CryptoKit verified.
private final class Memory: ArchiveByteStreamProtocol {
    let bytes: Data
    var pos = 0
    init(_ bytes: Data) { self.bytes = bytes }
    func read(into b: UnsafeMutableRawBufferPointer) throws -> Int {
        if cancelled { throw ArchiveError.ioError }
        let end = pos + min(b.count, bytes.count - pos)
        defer { pos = end }
        return bytes.copyBytes(to: b, from: pos..<end)
    }
    func read(into b: UnsafeMutableRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.invalidValue }
    func write(from b: UnsafeRawBufferPointer) throws -> Int { throw ArchiveError.invalidValue }
    func write(from b: UnsafeRawBufferPointer, atOffset offset: Int64) throws -> Int { throw ArchiveError.invalidValue }
    func seek(toOffset offset: Int64, relativeTo origin: FileDescriptor.SeekOrigin) throws -> Int64 { throw ArchiveError.invalidValue }
    func cancel() {}
    func close() throws {}
}

// Only the path, type, executable bit and file contents are copied. No links, devices,
// owners, flags, xattrs or ACLs. Never follow a link in a path already extracted.
private func extract(_ archive: ArchiveStream, _ root: Int32, _ total: Int64, _ count: Int64) throws {
    var left = UInt64(total), entries = count, metadata = UInt64(1 << 20), first = true
    let block = UnsafeMutableRawBufferPointer.allocate(byteCount: 65536, alignment: 16)
    defer { block.deallocate() }
    while let h = try archive.readHeader() {
        guard !cancelled, case .string(_, let path) = h.field(forKey: .init("PAT")),
              let type = h.entryType, type == .directory || type == .regularFile else { throw ArchiveError.invalidValue }
        // aa writes a header for the containing directory. Only app and its contents count.
        let container = first && path.isEmpty && type == .directory
        first = false
        var file: Int32 = -1
        defer { if file >= 0 { close(file) } }
        if !container {
            let parts = path.split(separator: "/", omittingEmptySubsequences: false)
            guard entries > 0, parts.first == "app", !path.utf8.contains(0),
                  !parts.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }),
                  let name = parts.last else { throw ArchiveError.invalidValue }
            entries -= 1
            let parent = openat(root, parts.count == 1 ? "." : parts.dropLast().joined(separator: "/"),
                                O_RDONLY | O_DIRECTORY | O_NOFOLLOW_ANY | O_CLOEXEC)
            guard parent >= 0 else { throw ArchiveError.ioError }
            defer { close(parent) }
            if type == .directory {
                guard mkdirat(parent, String(name), 0o755) == 0 else { throw ArchiveError.ioError }
            } else {
                guard parts.count > 1, case .uint(_, let mode) = h.field(forKey: .init("MOD")) else { throw ArchiveError.invalidValue }
                file = openat(parent, String(name), O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, mode & 0o111 == 0 ? 0o644 : 0o755)
                guard file >= 0 else { throw ArchiveError.ioError }
            }
        }
        var body = false
        for case .blob(let key, let size, _) in h {
            let data = key == .init("DAT")
            if data {
                guard !body, file >= 0, size <= left else { throw ArchiveError.invalidValue }
                body = true
                left -= size
            } else {
                guard size <= metadata else { throw ArchiveError.invalidValue }
                metadata -= size
            }
            var remaining = size
            while remaining > 0 {
                if cancelled { throw ArchiveError.ioError }
                let n = min(Int(remaining), block.count)
                try archive.readBlob(key: key, into: .init(rebasing: block[..<n]))
                if data {
                    var disk = statfs()
                    guard fstatfs(file, &disk) == 0, enough(disk, Int64(remaining + left)),
                          write(file, block.baseAddress, n) == n else { throw ArchiveError.ioError }
                }
                remaining -= UInt64(n)
            }
        }
        guard type == .directory || body else { throw ArchiveError.invalidValue }
    }
    guard left == 0, entries == 0, !cancelled else { throw ArchiveError.invalidValue }
}

/// 1 size, 2 checksum, 4 archive or disk, 5 cancelled.
@c(up_unpack) public func unpack(_ bytes: UnsafePointer<UInt8>, _ n: Int, _ size: Int64, _ sum: UnsafePointer<UInt8>, _ k: Int,
                                 _ into: UnsafePointer<UInt8>, _ m: Int, _ unpacked: Int64, _ entries: Int64) -> Int32 {
    guard n == size, (1...32 << 20).contains(n), (1...128 << 20).contains(unpacked), (1...4096).contains(entries) else { return 1 }
    if cancelled { return 5 }
    let copy = Data(bytes: bytes, count: n)
    guard k == 32, SHA256.hash(data: copy).elementsEqual(UnsafeBufferPointer(start: sum, count: k)) else { return 2 }
    let dir = string(into, m)
    guard mkdir(dir, 0o700) == 0 else { return 4 }
    let root = open(dir, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
    guard root >= 0 else { return 4 }
    defer { close(root) }
    do {
        try ArchiveByteStream.withStream(wrapping: Memory(copy)) { input in
            try ArchiveByteStream.withDecompressionStream(readingFrom: input, threadCount: 1) { plain in
                try ArchiveStream.withDecodeStream(readingFrom: plain, threadCount: 1) { stream in
                    try extract(stream, root, unpacked, entries)
                }
            }
        }
        return 0
    } catch { return cancelled ? 5 : 4 }
}

private func checkedCode(_ path: String, _ requirement: String) -> SecStaticCode? {
    var code: SecStaticCode?, wanted: SecRequirement?
    let how = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate | kSecCSRestrictSymlinks | SecCSFlags.noNetworkAccess.rawValue)
    guard SecStaticCodeCreateWithPath(URL(filePath: path) as CFURL, [], &code) == errSecSuccess, let code,
          SecRequirementCreateWithString(requirement as CFString, [], &wanted) == errSecSuccess, let wanted,
          SecStaticCodeCheckValidity(code, how, wanted) == errSecSuccess else { return nil }
    return code
}

@c(up_sound) public func sound(_ path: UnsafePointer<UInt8>, _ n: Int, _ id: UnsafePointer<UInt8>, _ i: Int, _ team: UnsafePointer<UInt8>, _ t: Int,
                               _ channel: UnsafePointer<UInt8>, _ c: Int, _ build: Int64, _ version: UnsafePointer<UInt8>, _ v: Int) -> Int32 {
    let id = string(id, i), team = string(team, t), app = string(path, n)
    guard !id.contains("\""), team.utf8.count == 10, team.utf8.allSatisfy({ (65...90).contains($0) || (48...57).contains($0) }) else { return 2 }
    let developer = "anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = \"\(team)\""
    let apple = developer + " and notarized"
    guard let code = checkedCode(app, "identifier \"\(id)\" and " + apple),
          checkedCode(app + "/Contents/Frameworks/libzonu-update-\(build).dylib", developer) != nil else { return 2 }
    var info: CFDictionary?
    guard SecCodeCopySigningInformation(code, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
          let plist = (info as? [String: Any])?[kSecCodeInfoPList as String] as? [String: Any] else { return 1 }
    func has(_ key: String, _ value: String) -> Bool { plist[key] as? String == value }
    return has("CFBundleIdentifier", id) && has("CFBundleVersion", String(build)) && has("ZonuVersion", string(version, v))
        && has("ZonuChannel", string(channel, c)) && has("ZonuUpdateTeam", team) ? 0 : 3
}

// Treat missing information about another instance as busy. Ignore stale entries only if the PID has exited.
private func alone(_ path: String, _ id: String) -> Bool {
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: id) where app.processIdentifier != getpid() {
        let pid = app.processIdentifier
        if pid > 0 && kill(pid, 0) != 0 && errno == ESRCH { continue }
        guard let other = app.bundleURL.flatMap(canonical), other != path else { return false }
    }
    return true
}

@c(up_alone) public func only(_ app: UnsafePointer<UInt8>, _ n: Int, _ id: UnsafePointer<UInt8>, _ i: Int) -> UInt32 {
    alone(string(app, n), string(id, i)) ? 1 : 0
}

// Launch Services can also report errors for a launch in progress, or a lost connection.
// Reverse the exchange only on an unambiguous refusal before any code could have run.
private func refused(_ error: NSError) -> Bool {
    let causes = [error, error.userInfo[NSUnderlyingErrorKey] as? NSError].compactMap { $0 }
    let refusals = [kLSExecutableIncorrectFormat, kLSIncompatibleApplicationVersionErr, kLSNotAnApplicationErr,
                    kLSIncompatibleSystemVersionErr, kLSNoLaunchPermissionErr, kLSNoExecutableErr]
    return causes.contains { cause in
        cause.domain == NSOSStatusErrorDomain && refusals.contains { Int($0) == cause.code }
    }
}

/// 0 started, 1 explicit refusal with no other process, 2 unknown. A timeout is never a refusal.
@c(up_launch) public func launch(_ path: UnsafePointer<UInt8>, _ n: Int) -> Int32 {
    let c = NSWorkspace.OpenConfiguration(), done = DispatchSemaphore(value: 0), result = Atomic<Int32>(2)
    c.createsNewApplicationInstance = true
    c.promptsUserIfNeeded = false
    var env: [String: String] = [:]
    for name in ["ZONU_HOME", "ZONU_NIGHTLY_HOME"] {
        if let p = getenv(name) {
            guard let value = String(validatingCString: p) else { return 2 }
            env[name] = value
        }
    }
    c.environment = env
    let app = string(path, n)
    NSWorkspace.shared.openApplication(at: URL(filePath: app), configuration: c) { running, error in
        if running != nil { result.store(0, ordering: .releasing) }
        else if let error, refused(error as NSError) { result.store(1, ordering: .releasing) }
        done.signal()
    }
    guard done.wait(timeout: .now() + 10) == .success else { return 2 }
    let answer = result.load(ordering: .acquiring)
    if answer == 1 {
        guard let id = Bundle.main.bundleIdentifier, alone(app, id) else { return 2 }
    }
    return answer
}
