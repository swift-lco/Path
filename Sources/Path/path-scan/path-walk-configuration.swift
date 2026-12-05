public struct PathWalkConfiguration: Sendable, Codable, Equatable {
    public var maxDepth: Int?
    public var includeHidden: Bool
    public var followSymlinks: Bool
    public var emitDirectories: Bool
    public var emitFiles: Bool
    public var directoryState: PathDirectoryState?
    /// A directory below the root holding an entry with one of these names
    /// is emitted with its own entries, but not descended into further
    /// (`Package.swift`: stop at a package, list its manifest).
    public var boundaries: Set<String>
    /// A directory below the root that cannot be listed is held back as
    /// `unreadable` instead of failing the walk.
    public var holdsUnreadable: Bool

    public init(
        maxDepth: Int? = nil,
        includeHidden: Bool = false,
        followSymlinks: Bool = false,
        emitDirectories: Bool = true,
        emitFiles: Bool = true,
        directoryState: PathDirectoryState? = nil,
        boundaries: Set<String> = [],
        holdsUnreadable: Bool = false
    ) {
        self.maxDepth = maxDepth
        self.includeHidden = includeHidden
        self.followSymlinks = followSymlinks
        self.emitDirectories = emitDirectories
        self.emitFiles = emitFiles
        self.directoryState = directoryState
        self.boundaries = boundaries
        self.holdsUnreadable = holdsUnreadable
    }

    private enum CodingKeys: String, CodingKey {
        case maxDepth, includeHidden, followSymlinks, emitDirectories, emitFiles, directoryState
        case boundaries, holdsUnreadable
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            maxDepth: try container.decodeIfPresent(Int.self, forKey: .maxDepth),
            includeHidden: try container.decodeIfPresent(Bool.self, forKey: .includeHidden) ?? false,
            followSymlinks: try container.decodeIfPresent(Bool.self, forKey: .followSymlinks) ?? false,
            emitDirectories: try container.decodeIfPresent(Bool.self, forKey: .emitDirectories) ?? true,
            emitFiles: try container.decodeIfPresent(Bool.self, forKey: .emitFiles) ?? true,
            directoryState: try container.decodeIfPresent(PathDirectoryState.self, forKey: .directoryState),
            boundaries: try container.decodeIfPresent(Set<String>.self, forKey: .boundaries) ?? [],
            holdsUnreadable: try container.decodeIfPresent(Bool.self, forKey: .holdsUnreadable) ?? false
        )
    }
}
