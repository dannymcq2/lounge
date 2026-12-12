import Foundation

/// Deterministic PRNG (SplitMix64). Same seed → same sequence on iOS, macOS, and Linux.
/// Do not use SystemRandomNumberGenerator for dealing or shuffling.
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

public enum SeededShuffle {
    /// Fisher–Yates using SplitMix64. Fixed algorithm for golden-deck reproducibility.
    public static func shuffle<T>(_ values: inout [T], seed: UInt64) {
        var rng = SplitMix64(seed: seed)
        guard values.count > 1 else { return }
        for i in stride(from: values.count - 1, through: 1, by: -1) {
            let j = Int(rng.next() % UInt64(i + 1))
            values.swapAt(i, j)
        }
    }

    public static func shuffled<T>(_ values: [T], seed: UInt64) -> [T] {
        var copy = values
        shuffle(&copy, seed: seed)
        return copy
    }
}
