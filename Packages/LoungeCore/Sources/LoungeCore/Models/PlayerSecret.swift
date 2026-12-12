import Foundation

/// Device secret sent to `POST /v1/register`. The server rejects anything shorter than 32 UTF-8 bytes.
public enum PlayerSecret {
    /// Matches `PlayerRegistry`: `playerSecret.utf8.count` must be at least this.
    public static let minimumUTF8Length = 32
    /// Raw random bytes inside a generated secret, before encoding.
    public static let generatedByteCount = 32

    public static func meetsMinimumLength(_ secret: String) -> Bool {
        secret.utf8.count >= minimumUTF8Length
    }

    /// 32 CSPRNG bytes, encoded so the string itself is longer than `minimumUTF8Length`.
    public static func generate() -> String {
        var bytes = [UInt8](repeating: 0, count: generatedByteCount)
        var rng = SystemRandomNumberGenerator()
        for index in bytes.indices {
            bytes[index] = UInt8.random(in: .min ... .max, using: &rng)
        }
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    /// Decodes a secret produced by `generate()`. Other strings may return nil.
    public static func decodedByteCount(_ secret: String) -> Int? {
        var base64 = secret
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }
        return Data(base64Encoded: base64)?.count
    }
}
