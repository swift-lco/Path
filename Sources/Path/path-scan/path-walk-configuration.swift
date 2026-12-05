public struct PathWalkConfiguration: Sendable, Codable, Equatable {
    public var maxDepth: Int?
    public var includeHidden: Bool
    public var followSymlinks: Bool
    public var emitDirectories: Bool
    public var emitFiles: Bool
    public var directoryState: PathDirectoryState?
    /// Directories with these names are neither entered nor emitted
    /// (`.build`, `node_modules`, a secret-holding `env`).
    public var skippingDirectories: Set<String>
    /// A directory below the root holding an entry with one of these names
    /// is emitted with its own entries, but not descended into further
    /// (`Package.swift`: stop at a package, list its manifest).
    public var boundaries: Set<String>

    public init(
        maxDepth: Int? = nil,
        includeHidden: Bool = false,
        followSymlinks: Bool = false,
        emitDirectories: Bool = true,
        emitFiles: Bool = true,
        directoryState: PathDirectoryState? = nil,
        skippingDirectories: Set<String> = [],
        boundaries: Set<String> = []
    ) {
        self.maxDepth = maxDepth
        self.includeHidden = includeHidden
        self.followSymlinks = followSymlinks
        self.emitDirectories = emitDirectories
        self.emitFiles = emitFiles
        self.directoryState = directoryState
        self.skippingDirectories = skippingDirectories
        self.boundaries = boundaries
    }

    private enum CodingKeys: String, CodingKey {
        case maxDepth, includeHidden, followSymlinks, emitDirectories, emitFiles, directoryState
        case skippingDirectories, boundaries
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
            skippingDirectories: try container.decodeIfPresent(Set<String>.self, forKey: .skippingDirectories) ?? [],
            boundaries: try container.decodeIfPresent(Set<String>.self, forKey: .boundaries) ?? []
        )
    }
}
