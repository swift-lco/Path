/// A directory the walk found and, by its configuration, did not walk
/// through: reported so a client can say what it left out and why.
public struct PathWalkHold: Sendable, Codable, Equatable {
    public enum Reason: Sendable, Codable, Equatable {
        /// Named in `skippingDirectories`: neither entered nor emitted.
        case skipped
        /// Holds an entry named in `boundaries` (that name): its own entries
        /// are listed, its subdirectories are not entered.
        case boundary(String)
    }

    public let directory: PathWalkEntry
    public let reason: Reason

    public init(
        directory: PathWalkEntry,
        reason: Reason
    ) {
        self.directory = directory
        self.reason = reason
    }
}

/// Everything a walk emitted, and the directories it held back.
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
