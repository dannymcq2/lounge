import Foundation

/// Shared display-name rules for app and server.
public enum DisplayName {
    public static let maxLength = 20

    public enum ValidationError: Error, Equatable, Sendable {
        case empty
        case tooLong(max: Int)
    }

    /// Trim whitespace; reject empty; enforce max length.
    public static func validate(_ raw: String) -> Result<String, ValidationError> {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .failure(.empty) }
        if trimmed.count > maxLength { return .failure(.tooLong(max: maxLength)) }
        return .success(trimmed)
    }

    public static func validatedOrThrow(_ raw: String) throws -> String {
        switch validate(raw) {
        case .success(let name): return name
        case .failure(let error): throw error
        }
    }
}

/// Fun default names for first launch. Never pulled from Messages.
public enum DefaultDisplayNames {
    private static let adjectives = [
        "Lucky", "Cosmic", "Snappy", "Chill", "Zesty", "Sunny", "Nifty", "Bold",
        "Jolly", "Peppy", "Swift", "Cozy", "Wild", "Mellow", "Bright", "Clever",
    ]

    private static let nouns = [
        "Llama", "Panda", "Falcon", "Otter", "Badger", "Comet", "Noodle", "Pixel",
        "Maple", "Kiwi", "Rocket", "Breeze", "Cactus", "Mango", "Echo", "Spark",
    ]

    /// Deterministic pick from a seed (tests); live clients pass a random seed.
    public static func random(seed: UInt64) -> String {
        var rng = SplitMix64(seed: seed)
        let adj = adjectives[Int(rng.next() % UInt64(adjectives.count))]
        let noun = nouns[Int(rng.next() % UInt64(nouns.count))]
        let name = "\(adj) \(noun)"
        // Guaranteed within maxLength by construction.
        return String(name.prefix(DisplayName.maxLength))
    }

    public static func random() -> String {
        var rng = SystemRandomNumberGenerator()
        let seed = rng.next()
        return random(seed: seed)
    }
}
