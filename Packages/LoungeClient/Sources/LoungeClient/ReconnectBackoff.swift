import Foundation

/// Exponential backoff with a little jitter, capped so a dead server is not hammered.
public enum ReconnectBackoff {
    public static let capSeconds = 30.0

    /// `attempt` is 0-based. `jitterUnit` is 0...1 and adds up to 20% on top of the base delay.
    public static func delaySeconds(attempt: Int, jitterUnit: Double) -> Double {
        let clampedAttempt = max(0, attempt)
        let base = min(pow(2.0, Double(clampedAttempt)), capSeconds)
        let unit = min(max(jitterUnit, 0), 1)
        return base * (1 + 0.2 * unit)
    }
}
