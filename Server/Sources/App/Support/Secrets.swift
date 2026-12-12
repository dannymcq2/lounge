import Crypto
import Foundation

enum Secrets {
    /// URL-safe random token. `SystemRandomNumberGenerator` is the OS CSPRNG on macOS and Linux.
    static func token(bytes count: Int = 32) -> String {
        var rng = SystemRandomNumberGenerator()
        let bytes = (0..<count).map { _ in UInt8.random(in: .min ... .max, using: &rng) }
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Match shuffle seed. Generated here only; never sent to clients or logged.
    static func seed() -> UInt64 {
        var rng = SystemRandomNumberGenerator()
        return UInt64.random(in: 1 ... .max, using: &rng)
    }

    static func hash(_ secret: String) -> String {
        SHA256.hash(data: Data(secret.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Compares without exiting early, so timing doesn't reveal how much matched.
    static func constantTimeEqual(_ a: String, _ b: String) -> Bool {
        let x = Array(a.utf8), y = Array(b.utf8)
        guard x.count == y.count else { return false }
        return zip(x, y).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }
}
