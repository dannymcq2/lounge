import Foundation

/// App Group container for non-secrets the app and the Messages extension both need.
/// The invite token is a join credential and stays in the message payload, not here.
public struct SharedTableStore {
    public static let suiteName = "group.com.dannymchugh.Lounge"
    public static let defaultServerBaseURL = "http://127.0.0.1:8080"

    /// The only keys this store writes. Identity secrets and invite tokens are not among them.
    public static let persistedKeys: Set<String> = [
        "displayName",
        "lastSessionId",
        "lastSeq",
        "serverBaseURL",
    ]

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = UserDefaults(suiteName: SharedTableStore.suiteName) ?? .standard) {
        self.defaults = defaults
    }

    public var displayName: String {
        get { defaults.string(forKey: "displayName") ?? "" }
        nonmutating set { defaults.set(newValue, forKey: "displayName") }
    }

    public var lastSessionId: String? {
        get { defaults.string(forKey: "lastSessionId") }
        nonmutating set { defaults.set(newValue, forKey: "lastSessionId") }
    }

    public var lastSeq: UInt64 {
        get { UInt64(defaults.integer(forKey: "lastSeq")) }
        nonmutating set { defaults.set(Int(newValue), forKey: "lastSeq") }
    }

    public var serverBaseURL: String {
        get {
            let stored = defaults.string(forKey: "serverBaseURL") ?? ""
            return stored.isEmpty ? Self.defaultServerBaseURL : stored
        }
        nonmutating set { defaults.set(newValue, forKey: "serverBaseURL") }
    }
}
