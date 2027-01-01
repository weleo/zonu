// The cryptography of sync is Apple's, and so are the network and its TLS. Loaded only when somebody syncs.
import CryptoKit
import Foundation
import Security
import Synchronization


private func data(_ p: UnsafePointer<UInt8>, _ n: Int) -> Data { n == 0 ? Data() : Data(bytes: p, count: n) }
private func string(_ p: UnsafePointer<UInt8>, _ n: Int) -> String { String(decoding: UnsafeBufferPointer(start: p, count: n), as: UTF8.self) }

@c(sync_fill) public func fill(_ out: UnsafeMutablePointer<UInt8>, _ n: Int) -> UInt32 {
    SecRandomCopyBytes(kSecRandomDefault, n, out) == errSecSuccess ? 1 : 0
}

@c(sync_derive) public func derive(_ secret: UnsafePointer<UInt8>, _ s: Int, _ info: UnsafePointer<UInt8>, _ i: Int,
                                   _ out: UnsafeMutablePointer<UInt8>, _ n: Int) -> UInt32 {
    HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: data(secret, s)), salt: Data("zonu-sync-v1".utf8),
                           info: data(info, i), outputByteCount: n)
        .withUnsafeBytes { UnsafeMutableRawPointer(out).copyMemory(from: $0.baseAddress!, byteCount: n) }
    return 1
}

@c(sync_hash) public func digest(_ bytes: UnsafePointer<UInt8>, _ n: Int, _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard room == SHA256.byteCount else { return 0 }
    SHA256.hash(data: UnsafeRawBufferPointer(start: bytes, count: n))
        .withUnsafeBytes { UnsafeMutableRawPointer(out).copyMemory(from: $0.baseAddress!, byteCount: room) }
    return 1
}

/// The ciphertext and then the tag.
@c(sync_seal) public func seal(_ key: UnsafePointer<UInt8>, _ k: Int, _ nonce: UnsafePointer<UInt8>, _ o: Int,
                               _ aad: UnsafePointer<UInt8>, _ a: Int, _ plain: UnsafePointer<UInt8>, _ n: Int,
                               _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard k == 32, o == 12, room == n + 16, let nonce = try? AES.GCM.Nonce(data: data(nonce, o)),
          let box = try? AES.GCM.seal(UnsafeRawBufferPointer(start: plain, count: n), using: SymmetricKey(data: data(key, k)),
                                      nonce: nonce, authenticating: data(aad, a)), box.ciphertext.count == n else { return 0 }
    box.ciphertext.copyBytes(to: out, count: n)
    box.tag.copyBytes(to: out + n, count: 16)
    return 1
}

@c(sync_open) public func open(_ key: UnsafePointer<UInt8>, _ k: Int, _ nonce: UnsafePointer<UInt8>, _ o: Int,
                               _ aad: UnsafePointer<UInt8>, _ a: Int, _ sealed: UnsafePointer<UInt8>, _ n: Int,
                               _ out: UnsafeMutablePointer<UInt8>, _ room: Int) -> UInt32 {
    guard k == 32, o == 12, n == room + 16, let nonce = try? AES.GCM.Nonce(data: data(nonce, o)),
          let box = try? AES.GCM.SealedBox(nonce: nonce, ciphertext: UnsafeRawBufferPointer(start: sealed, count: room),
                                           tag: UnsafeRawBufferPointer(start: sealed + room, count: 16)),
          let plain = try? AES.GCM.open(box, using: SymmetricKey(data: data(key, k)), authenticating: data(aad, a)),
          plain.count == room else { return 0 }
    plain.copyBytes(to: out, count: room)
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
    return URLSession(configuration: c)
}()

/// Only over TLS, except to this Mac itself.
private func request(_ method: String, _ address: String, _ bearer: String) -> URLRequest? {
    guard let url = URL(string: address), let host = url.host(), url.user() == nil else { return nil }
    guard url.scheme == "https" || url.scheme == "http" && ["127.0.0.1", "::1", "localhost"].contains(host) else { return nil }
    var r = URLRequest(url: url)
    r.httpMethod = method
    r.setValue("Bearer " + bearer, forHTTPHeaderField: "Authorization")
    return r
}

private class Safe: NSObject, URLSessionDataDelegate {
    // Keep the system's TLS verification. Never provide a client certificate or credentials.
    func urlSession(_ s: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        let trust = challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust
        completionHandler(trust ? .performDefaultHandling : .cancelAuthenticationChallenge, nil)
    }
    // The bearer must not go anywhere else.
    func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}

/// A late callback can only touch this buffer, never memory of the calling program.
private final class Loader: Safe, @unchecked Sendable {
    let done = DispatchSemaphore(value: 0), most: Int
    var bytes = Data(), status = 0, wait = 0
    init(_ limit: Int) { most = limit }

    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        guard let http = r as? HTTPURLResponse, r.expectedContentLength <= most else { completionHandler(.cancel); return }
        status = http.statusCode
        wait = min(max(Int(http.value(forHTTPHeaderField: "Retry-After") ?? "") ?? 0, 0), 86_400)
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
                               _ bearer: UnsafePointer<UInt8>, _ b: Int, _ body: UnsafePointer<UInt8>, _ n: Int,
                               _ out: UnsafeMutablePointer<UInt8>, _ room: Int, _ about: UnsafeMutablePointer<UInt64>, _ two: Int) -> Int64 {
    guard two == 2 else { return 0 }
    about[0] = 0
    about[1] = 0
    let method = string(method, m)
    guard var r = request(method, string(address, u), string(bearer, b)) else { return 0 }
    if method == "POST" || method == "PUT" {
        r.httpBody = data(body, n)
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
    about[0] = UInt64(loader.status)
    about[1] = UInt64(loader.wait)
    loader.bytes.copyBytes(to: out, count: loader.bytes.count)
    return Int64(loader.bytes.count)
}

// ---- What is new ----

/// The stream on which the server says that there is something new, and nothing else.
private final class Listener: Safe, @unchecked Sendable {
    let changed = NSCondition()
    var head: UInt64 = 0, told: UInt64 = 0, closed = false, line = Data()
    var task: URLSessionDataTask?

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

@c(sync_listen) public func listen(_ address: UnsafePointer<UInt8>, _ u: Int, _ bearer: UnsafePointer<UInt8>, _ b: Int) -> UInt32 {
    guard var r = request("GET", string(address, u), string(bearer, b)) else { return 0 }
    r.setValue("text/event-stream", forHTTPHeaderField: "Accept")
    r.setValue(listenerName, forHTTPHeaderField: "Zonu-Listener")
    let new = Listener(), task = session.dataTask(with: r)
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
