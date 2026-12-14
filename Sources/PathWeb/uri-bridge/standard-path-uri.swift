import Path
import URI

// StandardPath is a normalized lexical path; URI.Path keeps exactly what was
// written. Going to a URI path always works and encodes each segment. Coming
// back normalizes, which can lose empty segments, the trailing slash and dot
// segments; the initializer says so in its label.

public extension URI.Path {
    /// The path of `path`, with the filetype on its last segment and every
    /// segment percent-encoded, so a segment never becomes two.
    init(
        _ path: StandardPath,
        as relativity: PathRelativity = .root,
        filetype: Bool = true
    ) {
        var values = path.segments.map(\.value)

        if filetype, let type = path.filetype {
            if values.isEmpty {
                values = [type.component]
            } else {
                values[values.count - 1] += type.component
            }
        }

        var result: URI.Path = relativity == .root ? .root : .empty

        for value in values {
            result = result.appending(
                value: value
            )
        }

        self = result
    }
}

public extension StandardPath {
    /// The decoded segments of `path`, normalized the way `StandardPath(rawPath:)`
    /// normalizes: empty and `.` segments dropped, `..` resolved, a decoded `/`
    /// splitting its segment.
    init(
        normalizing path: URI.Path
    ) {
        self.init(
            rawPath: path.segments
                .map(\.value)
                .joined(separator: "/")
        )
    }
}

public extension URI.Reference {
    /// A path-only reference to `path` (`/a/b.html?v=2#top`).
    static func local(
        _ path: StandardPath,
        as relativity: PathRelativity = .root,
        query: URI.Query? = nil,
        fragment: URI.Fragment? = nil
    ) -> Self {
        .path(
            URI.Path(
                path,
                as: relativity
            ),
            query: query,
            fragment: fragment
        )
    }
}

public extension URI.Origin {
    /// `path` on this origin (`https://example.com/a/b.html`).
    func uri(
        path: StandardPath,
        query: URI.Query? = nil,
        fragment: URI.Fragment? = nil
    ) -> URI {
        uri(
            path: URI.Path(path),
            query: query,
            fragment: fragment
        )
    }
}

public extension URI.Query {
    /// `v=<version>`, the cache-busting query of versioned assets.
    static func version(
        _ version: String
    ) -> Self {
        .init(
            items: [
                .init(
                    name: "v",
                    value: version
                ),
            ]
        )
    }
}
