import Foundation

public enum BuildChannel {
    /// Debug and TestFlight builds. App Store builds are false.
    public static let isTesting: Bool = {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }()
}

/// Testing-build-only switches. Every getter reads false in App Store builds.
public enum DeveloperSettings {
    private static let alwaysHostKey = "dev.alwaysHostOnJoin"

    public static var alwaysHostOnJoin: Bool {
        get { BuildChannel.isTesting && UserDefaults.standard.bool(forKey: alwaysHostKey) }
        set { UserDefaults.standard.set(newValue, forKey: alwaysHostKey) }
    }
}
