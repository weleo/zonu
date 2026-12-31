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
if args[1] == "fixture" || args[1] == "rotate" {
    let rotate = args[1] == "rotate"
    let recovery = rotate ? try Key(rawRepresentation: Data(contentsOf: scratch).suffix(32)) : Key()
    let keys = [Key(), recovery]
    let options: Data.WritingOptions = rotate ? [] : .withoutOverwriting
    try (keys[0].rawRepresentation + keys[1].rawRepresentation).write(to: scratch, options: options)
    let pins = keys.map { $0.publicKey.rawRepresentation.base64EncodedString() + "\n" }.joined()
    try Data(pins.utf8).write(to: URL(filePath: args[3]), options: options)
} else {
    try Data().write(to: work.appending(path: "sign-called"))
    let bytes = try Data(contentsOf: scratch)
    let primary = args[1] == "sign" || FileManager.default.fileExists(atPath: work.appending(path: "force-primary").path)
    let key = try Key(rawRepresentation: primary ? bytes.prefix(32) : bytes.suffix(32))
    let payload = try Data(contentsOf: URL(filePath: args[4]))
    let signature = try key.signature(for: Data("zonu update feed 1\n".utf8) + payload)
    try (Data("zonu-1 \(signature.base64EncodedString())\n".utf8) + payload).write(to: URL(filePath: args[5]))
}
