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
