// Only built by release_test.sh. The harness creates W in its own mktemp directory.
// This signer knows no Keychain APIs. It signs across processes with disposable test seeds.
import CryptoKit
import Foundation

let args = CommandLine.arguments
let work = URL(filePath: ProcessInfo.processInfo.environment["W"]!)
let channel = args[2]
let scratch = work.appending(path: "test-" + channel)
typealias Key = Curve25519.Signing.PrivateKey
umask(0o077)
if args[1] == "fixture" {
    let keys = [Key(), Key()]
    try (keys[0].rawRepresentation + keys[1].rawRepresentation).write(to: scratch, options: .withoutOverwriting)
    let pins = keys.map { $0.publicKey.rawRepresentation.base64EncodedString() + "\n" }.joined()
    try Data(pins.utf8).write(to: URL(filePath: args[3]), options: .withoutOverwriting)
} else {
    try Data().write(to: work.appending(path: "sign-called"))
    let bytes = try Data(contentsOf: scratch)
    let key = try Key(rawRepresentation: args[1] == "sign" ? bytes.prefix(32) : bytes.suffix(32))
    let payload = try Data(contentsOf: URL(filePath: args[4]))
    let signature = try key.signature(for: Data("zonu update feed 1\n".utf8) + payload)
    try (Data("zonu-1 \(signature.base64EncodedString())\n".utf8) + payload).write(to: URL(filePath: args[5]))
}
