// The cryptography of sync is Apple's, and so are the network and its TLS. Loaded only when somebody syncs.
import CryptoKit
import Foundation
import Security
import Synchronization


private func data(_ p: UnsafePointer<UInt8>, _ n: Int) -> Data { n == 0 ? Data() : Data(bytes: p, count: n) }
private func string(_ p: UnsafePointer<UInt8>, _ n: Int) -> String { String(decoding: UnsafeBufferPointer(start: p, count: n), as: UTF8.self) }
/// For secrets. CryptoKit wipes its own copy, and there is no other.
private func view(_ p: UnsafePointer<UInt8>, _ n: Int) -> UnsafeRawBufferPointer { UnsafeRawBufferPointer(start: p, count: n) }

@c(sync_fill) public func fill(_ out: UnsafeMutablePointer<UInt8>, _ n: Int) -> UInt32 {
    n >= 0 && SecRandomCopyBytes(kSecRandomDefault, n, out) == errSecSuccess ? 1 : 0
}

@c(sync_derive) public func derive(_ secret: UnsafePointer<UInt8>, _ s: Int, _ info: UnsafePointer<UInt8>, _ i: Int,
                                   _ out: UnsafeMutablePointer<UInt8>, _ n: Int) -> UInt32 {
    guard s > 0, i >= 0, n > 0, n <= 255 * SHA256.byteCount else { return 0 }
    HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: view(secret, s)), salt: Data("zonu-sync-v1".utf8),
                           info: data(info, i), outputByteCount: n)
        .withUnsafeBytes { UnsafeMutableRawPointer(out).copyMemory(from: $0.baseAddress!, byteCount: n) }
    return 1
}

@c(sync_hash) public func digest(_ bytes: UnsafePointer<UInt8>, _ n: Int, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard n >= 0, room == SHA256.byteCount else { return 0 }
    SHA256.hash(data: view(bytes, n))
        .withUnsafeBytes { UnsafeMutableRawPointer(out).copyMemory(from: $0.baseAddress!, byteCount: room) }
    return 1
}

/// The public half of an Ed25519 key.
@c(sync_public) public func publicHalf(_ seed: UnsafePointer<UInt8>, _ s: Int, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard s == 32, room == 32, let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: view(seed, s)) else { return 0 }
    key.publicKey.rawRepresentation.copyBytes(to: out, count: room)
    return 1
}

/// Each record has a key of its own. So the limit for random nonces counts per record id and not for the whole book.
private func recordKey(_ key: UnsafePointer<UInt8>, _ record: UnsafePointer<UInt8>) -> SymmetricKey {
    HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: view(key, 32)), salt: view(record, 16),
                           info: Data("zonu-sync-record-v1".utf8), outputByteCount: 32)
}

/// The ciphertext and then the tag.
@c(sync_seal) public func seal(_ key: UnsafePointer<UInt8>, _ k: Int, _ record: UnsafePointer<UInt8>, _ r: Int,
                               _ nonce: UnsafePointer<UInt8>, _ o: Int,
                               _ aad: UnsafePointer<UInt8>, _ a: Int, _ plain: UnsafePointer<UInt8>, _ n: Int,
                               _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard k == 32, r == 16, o == 12, a >= 0, n >= 0, room == n + 16, let nonce = try? AES.GCM.Nonce(data: data(nonce, o)),
          let box = try? AES.GCM.seal(UnsafeRawBufferPointer(start: plain, count: n), using: recordKey(key, record),
                                      nonce: nonce, authenticating: data(aad, a)), box.ciphertext.count == n else { return 0 }
    box.ciphertext.copyBytes(to: out, count: n)
    box.tag.copyBytes(to: out + n, count: 16)
    return 1
}

@c(sync_open) public func open(_ key: UnsafePointer<UInt8>, _ k: Int, _ record: UnsafePointer<UInt8>, _ r: Int,
                               _ nonce: UnsafePointer<UInt8>, _ o: Int,
                               _ aad: UnsafePointer<UInt8>, _ a: Int, _ sealed: UnsafePointer<UInt8>, _ n: Int,
                               _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard k == 32, r == 16, o == 12, a >= 0, room >= 0, n == room + 16, let nonce = try? AES.GCM.Nonce(data: data(nonce, o)),
          let box = try? AES.GCM.SealedBox(nonce: nonce, ciphertext: UnsafeRawBufferPointer(start: sealed, count: room),
                                           tag: UnsafeRawBufferPointer(start: sealed + room, count: 16)),
          var plain = try? AES.GCM.open(box, using: recordKey(key, record), authenticating: data(aad, a)),
          plain.count == room else { return 0 }
    plain.copyBytes(to: out, count: room)
    // The caller has it now. Leave no second copy in freed memory.
    plain.withUnsafeMutableBytes { _ = memset_s($0.baseAddress, $0.count, 0, $0.count) }
    return 1
}

// ---- The sync number ----

/// Limit every operation to the login keychain, even if the user has several.
private func item(_ service: UnsafePointer<UInt8>, _ n: Int, adding: Bool = false) -> [CFString: Any]? {
    guard n > 0 else { return nil }
    var login: SecKeychain?
    var status: SecKeychainStatus = 0
    let path = NSHomeDirectory() + "/Library/Keychains/login.keychain-db"
    guard SecKeychainOpen(path, &login) == errSecSuccess, let login,
          SecKeychainGetStatus(login, &status) == errSecSuccess, status & kSecUnlockStateStatus != 0 else { return nil }
    var query: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword, kSecAttrService: string(service, n), kSecAttrAccount: "Sync ID",
        kSecUseDataProtectionKeychain: false, kSecAttrSynchronizable: false
    ]
    if adding { query[kSecUseKeychain] = login }
    else { query[kSecMatchSearchList] = [login] }
    return query
}

@c(sync_keep) public func keep(_ service: UnsafePointer<UInt8>, _ n: Int,
                               _ secret: UnsafePointer<UInt8>, _ size: Int) -> OSStatus {
    guard size == 16 else { return errSecParam }
    guard var add = item(service, n, adding: true) else { return errSecNotAvailable }
    let value = data(secret, size)
    add[kSecValueData] = value
    let status = SecItemAdd(add as CFDictionary, nil)
    guard status == errSecDuplicateItem, let query = item(service, n) else { return status }
    return SecItemUpdate(query as CFDictionary, [kSecValueData: value] as CFDictionary)
}

@c(sync_read) public func readNumber(_ service: UnsafePointer<UInt8>, _ n: Int,
                                      _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> OSStatus {
    guard room == 16 else { return errSecParam }
    guard var query = item(service, n) else { return errSecNotAvailable }
    query[kSecReturnData] = true
    var result: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &result)
    // A search that fails also says "not found". Only a keychain that is still unlocked makes that mean "no number".
    if status == errSecItemNotFound && item(service, n) == nil { return errSecNotAvailable }
    guard status == errSecSuccess else { return status }
    guard let bytes = result as? Data, bytes.count == room else { return errSecDecode }
    bytes.copyBytes(to: out, count: room)
    return errSecSuccess
}

@c(sync_forget) public func forget(_ service: UnsafePointer<UInt8>, _ n: Int) -> OSStatus {
    guard let query = item(service, n) else { return errSecNotAvailable }
    return SecItemDelete(query as CFDictionary)
}

// ---- The way to the server ----

/// Nothing is kept: no cache, no cookies, no passwords. A connection stays open for the next request.
private let session: URLSession = {
    let c = URLSessionConfiguration.ephemeral
    c.urlCache = nil
    c.httpCookieStorage = nil
    c.httpShouldSetCookies = false
    c.urlCredentialStorage = nil
    c.requestCachePolicy = .reloadIgnoringLocalCacheData
    // This is also how long a stream may be silent, which is twice the heartbeat of the server.
    c.timeoutIntervalForRequest = 30
    c.httpAdditionalHeaders = ["User-Agent": "Zonu"]
    c.tlsMinimumSupportedProtocolVersion = .TLSv13
    return URLSession(configuration: c)
}()

/// Only over TLS. The library for the tests may also ask this Mac itself without.
private func isAllowed(_ url: URL, _ host: String) -> Bool {
#if ZONU_LOOPBACK
    if url.scheme == "http" && ["127.0.0.1", "::1", "localhost"].contains(host) { return true }
#endif
    return url.scheme == "https"
}

private func base64url(_ bytes: some Sequence<UInt8>) -> String {
    Data(bytes).base64EncodedString().replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
}

/// How many seconds the server's clock is ahead of this one. A Mac whose clock is wrong still syncs.
private let ahead = Atomic<Int>(0)
private func clock() -> Int { Int(Date().timeIntervalSince1970) }

/// Signed for this method, path and body, and for a few minutes. See sync/vectors/README.md.
private func request(_ method: String, _ address: String, _ seed: UnsafeRawBufferPointer, _ body: Data, _ skew: Int) -> URLRequest? {
    guard let url = URL(string: address), let host = url.host(), isAllowed(url, host), url.user() == nil, url.password() == nil,
          url.query() == nil, url.fragment() == nil, let key = try? Curve25519.Signing.PrivateKey(rawRepresentation: seed) else { return nil }
    // A clock before 1970 still has to make a well-formed request, or it never hears the right time.
    let time = min(max(clock() + skew, 0), 999_999_999_999), digest = base64url(SHA256.hash(data: body))
    let statement = "zonu-sync-v1 request\n\(method)\n\(url.path())\n\(time)\n\(digest)"
    guard let signature = try? key.signature(for: Data(statement.utf8)) else { return nil }
    var r = URLRequest(url: url)
    r.httpMethod = method
    r.setValue("Zonu \(base64url(key.publicKey.rawRepresentation)).\(time).\(digest).\(base64url(signature))", forHTTPHeaderField: "Authorization")
    return r
}

private class Safe: NSObject, URLSessionDataDelegate {
    // Keep the system's TLS verification. Never provide a client certificate or credentials.
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let trust = challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust
        completionHandler(trust ? .performDefaultHandling : .cancelAuthenticationChallenge, nil)
    }
    // Nothing goes anywhere else.
    func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}

/// A late callback can only touch this buffer, never memory of the calling program.
private final class Loader: Safe, @unchecked Sendable {
    let done = DispatchSemaphore(value: 0), most: Int
    var bytes = Data(), status = 0, wait = 0, time: Int?
    init(_ limit: Int) { most = limit }

    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        guard let http = r as? HTTPURLResponse, r.expectedContentLength <= most else { completionHandler(.cancel); return }
        status = http.statusCode
        wait = min(max(Int(http.value(forHTTPHeaderField: "Retry-After") ?? "") ?? 0, 0), 86_400)
        time = http.value(forHTTPHeaderField: "Zonu-Time").flatMap(Int.init).flatMap { (0...999_999_999_999).contains($0) ? $0 : nil }
        completionHandler(.allow)
    }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard data.count <= most - bytes.count else { status = 0; dataTask.cancel(); return }
        bytes.append(data)
    }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if error != nil { status = 0 }
        done.signal()
    }
}

/// The app has one sender. The trial runs two of them in the same process.
private struct Line: ~Copyable {
    var halted = false
    var tasks = [Int: URLSessionDataTask]()
    var listener: Listener?
}
private let line = Mutex(Line())

/// Zonu quits: nothing is worth waiting for any more. Whatever was sent may still arrive.
@c(sync_halt) public func halt(_ on: UInt32) {
    line.withLock { l in
        l.halted = on != 0
        if l.halted { for task in l.tasks.values { task.cancel() } }
    }
}

/// Gives the length of the answer. `about` gets the status, or 0 if nothing whole came back, and the seconds to wait.
@c(sync_send) public func send(_ method: UnsafePointer<UInt8>, _ m: Int, _ address: UnsafePointer<UInt8>, _ u: Int,
                               _ signer: UnsafePointer<UInt8>, _ s: Int, _ body: UnsafePointer<UInt8>, _ n: Int,
                               _ out: UnsafeMutablePointer<UInt8>, _ room: Int, _ about: UnsafeMutablePointer<UInt64>, _ two: Int) -> Int64 {
    guard two == 2, m >= 0, u >= 0, s == 32, n >= 0, room >= 0 else { return 0 }
    about[0] = 0
    about[1] = 0
    let method = string(method, m), address = string(address, u)
    let hasBody = method == "POST" || method == "PUT", body = hasBody ? data(body, n) : Data()
    var skew = ahead.load(ordering: .relaxed)
    for isFirst in [true, false] {
        guard var r = request(method, address, view(signer, s), body, skew) else { return 0 }
        if hasBody {
            r.httpBody = body
            r.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        }
        let loader = Loader(room), task = session.dataTask(with: r)
        task.delegate = loader
        let id = task.taskIdentifier
        let goes = line.withLock { l in
            if !l.halted { l.tasks[id] = task }
            return !l.halted
        }
        guard goes else { task.cancel(); return 0 }
        defer { line.withLock { $0.tasks[id] = nil } }
        task.resume()
        if loader.done.wait(timeout: .now() + 120) == .timedOut { task.cancel(); return 0 }
        guard loader.status != 0 else { return 0 }
        if isFirst, loader.status == 401, let time = loader.time {
            // Only the clock was wrong. Once more by the server's.
            skew = time - clock()
            ahead.store(skew, ordering: .relaxed)
            continue
        }
        about[0] = UInt64(loader.status)
        about[1] = UInt64(loader.wait)
        loader.bytes.copyBytes(to: out, count: loader.bytes.count)
        return Int64(loader.bytes.count)
    }
    return 0
}

// ---- What is new ----

/// The stream on which the server says that there is something new, and nothing else.
private final class Listener: Safe, @unchecked Sendable {
    let changed = NSCondition()
    var head: UInt64, told: UInt64, closed = false, line = Data()
    var task: URLSessionDataTask?
    init(_ since: UInt64) { head = since; told = since }

    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        completionHandler((r as? HTTPURLResponse)?.statusCode == 200 ? .allow : .cancel)
    }
    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        for b in data {
            if b != 10 {
                // No line is longer than "data: " and a number.
                if line.count < 64 { line.append(b) }
                continue
            }
            let text = String(decoding: line, as: UTF8.self)
            line.removeAll()
            guard text.hasPrefix("data: "), let n = UInt64(text.dropFirst(6)) else { continue }
            changed.withLock { head = max(head, n); changed.signal() }
        }
    }
    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        changed.withLock { closed = true; changed.signal() }
    }
}

/// Made anew at every launch. With it the next stream takes over the place of one the server still believes in.
private let listenerName = UUID().uuidString.replacing("-", with: "").lowercased()

/// `since` is what this device has already. The server isn't told.
@c(sync_listen) public func listen(_ address: UnsafePointer<UInt8>, _ u: Int, _ signer: UnsafePointer<UInt8>, _ s: Int, _ since: UInt64) -> UInt32 {
    guard u >= 0, s == 32,
          var r = request("GET", string(address, u), view(signer, s), Data(), ahead.load(ordering: .relaxed)) else { return 0 }
    r.setValue("text/event-stream", forHTTPHeaderField: "Accept")
    r.setValue(listenerName, forHTTPHeaderField: "Zonu-Listener")
    let new = Listener(since), task = session.dataTask(with: r)
    task.delegate = new
    new.task = task
    // A queued listen can arrive even after halt and hush. Publish it under the same lock as halt.
    let (goes, old) = line.withLock { l -> (Bool, Listener?) in
        guard !l.halted else { return (false, nil) }
        let old = l.listener
        l.listener = new
        return (true, old)
    }
    guard goes else { task.cancel(); return 0 }
    old?.task?.cancel()
    task.resume()
    return 1
}

/// Waits for news. Gives the newest number, 0 if there was none in that time, or -1 if the stream has ended. Then
/// somebody has to pull and listen again.
@c(sync_heard) public func heard(_ ms: UInt32) -> Int64 {
    guard let l = line.withLock({ $0.listener }) else { return -1 }
    l.changed.lock()
    defer { l.changed.unlock() }
    let until = Date(timeIntervalSinceNow: Double(ms) / 1000)
    while l.head == l.told && !l.closed { if !l.changed.wait(until: until) { break } }
    if l.head > l.told {
        l.told = l.head
        return Int64(clamping: l.head)
    }
    return l.closed ? -1 : 0
}

@c(sync_hush) public func hush() {
    let old = line.withLock { l in let old = l.listener; l.listener = nil; return old }
    old?.task?.cancel()
    old?.changed.withLock { old?.closed = true; old?.changed.broadcast() }
}
