/// An entry the walk found and did not walk through or emit: reported so a
/// client can say what it left out and why.
public struct PathWalkHold: Sendable, Codable, Equatable {
    public enum Reason: Sendable, Codable, Equatable {
        /// Withheld by the walk's policy (for an access-controlled walk,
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

/// Which directories below the root a walk holds back, decided as it goes:
/// a held directory is never listed (unlike filtering results afterwards).
public struct PathWalkPolicy: Sendable {
    let hold: @Sendable (PathWalkEntry) -> PathWalkHold.Reason?

    /// `hold` returns why a directory is held back, or nil to enter it.
    public init(
        _ hold: @escaping @Sendable (PathWalkEntry) -> PathWalkHold.Reason?
    ) {
        self.hold = hold
    }
}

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
