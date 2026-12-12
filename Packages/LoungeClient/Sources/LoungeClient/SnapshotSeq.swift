import Foundation

/// Frames are full snapshots. A seq older than one already applied is stale and must be ignored.
public enum SnapshotSeq {
    public static func shouldApply(seq: UInt64, alreadyApplied: UInt64?) -> Bool {
        guard let alreadyApplied else { return true }
        return seq >= alreadyApplied
    }
}
