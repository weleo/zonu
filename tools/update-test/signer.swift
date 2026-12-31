// Four disposable signing keys. Only public keys and complete envelopes ever leave this process.
import CryptoKit
import Foundation

let keys = (0..<4).map { _ in Curve25519.Signing.PrivateKey() }
for key in keys {
    print(key.publicKey.rawRepresentation.base64EncodedString())
}
fflush(stdout)
while let line = readLine(), let first = line.first?.wholeNumberValue, keys.indices.contains(first) {
    let bytes = Data(line.dropFirst().utf8) + Data([10])
    let sig = try keys[first].signature(for: Data("zonu update feed 1\n".utf8) + bytes)
    print("zonu-1 " + sig.base64EncodedString())
    fflush(stdout)
}
