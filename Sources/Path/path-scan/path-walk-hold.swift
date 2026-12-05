/// An entry the walk found and did not walk through or emit: reported so a
/// client can say what it left out and why.
public struct PathWalkHold: Sendable, Codable, Equatable {
    public enum Reason: Sendable, Codable, Equatable {
        /// Withheld by the walker's pruning (for an access-controlled walk,
        /// a deny rule; its reason): a directory is not entered, a file not emitted.
        case withheld(String?)
        /// Holds an entry named in `boundaries` (that name): its own entries
        /// are listed, its subdirectories are not entered.
        case boundary(String)
        /// Could not be listed (permissions, a sandbox); with
        /// `holdsUnreadable`, instead of failing the walk.
        case unreadable
    }

    public let entry: PathWalkEntry
    public let reason: Reason

    public init(
        entry: PathWalkEntry,
        reason: Reason
    ) {
        self.entry = entry
        self.reason = reason
    }
}

/// Whether a walk enters a directory it found below its root.
public enum PathWalkPruneDecision: Sendable, Equatable {
    case enter
    /// Not entered nor emitted; held back with this reason.
    case withhold(reason: String?)
}

/// Decides per directory, during the walk, so a pruned subtree is never
/// listed (unlike filtering the results afterwards).
public typealias PathWalkPruning = @Sendable (PathWalkEntry) -> PathWalkPruneDecision

/// Everything a walk emitted, and what it held back.
public struct PathWalkReport: Sendable, Codable, Equatable {
    public let entries: [PathWalkEntry]
    /// Sorted by path.
    public let held: [PathWalkHold]

    public init(
        entries: [PathWalkEntry],
        held: [PathWalkHold]
    ) {
        self.entries = entries
        self.held = held
    }
}
