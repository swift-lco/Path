import Foundation
import FileTypes

public extension PathExpression {
    func matches(
        path candidate: StandardPath,
        type: PathSegmentType,
        relativeTo anchor: PathAnchor = .cwd
    ) -> Bool {
        guard terminalHintMatches(type: type) else {
            return false
        }

        if pattern.isConcrete {
            return resolvedConcretePath(
                relativeTo: anchor
            ) == candidate
        }

        let rootPath = StandardPath(
            fileURL: scanRoot(relativeTo: anchor),
            terminalHint: .directory,
            inferFileType: false
        )

        guard let relative = candidate.relative(to: rootPath) else {
            return false
        }

        return scanPattern.matches(relative)
    }
}

private extension PathExpression {
    func resolvedConcretePath(
        relativeTo anchor: PathAnchor
    ) -> StandardPath {
        let baseURL = resolvedAnchor(
            relativeTo: anchor
        )
        .directory_url

        let basePath = StandardPath(
            fileURL: baseURL,
            terminalHint: .directory,
            inferFileType: false
        )

        var components = pattern.staticPrefixStrings
        var filetype: AnyFileType?

        if terminalHint != .directory,
           let last = components.last,
           let parsedType = try? AnyFileType(filename: last) {
            let stem = String(
                last.dropLast(parsedType.component.count)
            )

            if !stem.isEmpty {
                components[components.count - 1] = stem
                filetype = parsedType
            }
        }

        guard !components.isEmpty else {
            return basePath
        }

        return StandardPath(
            from: basePath,
            components,
            filetype: filetype
        )
    }

    func terminalHintMatches(
        type: PathSegmentType
    ) -> Bool {
        switch terminalHint {
        case .unspecified:
            return true

        case .file:
            return type == .file

        case .directory:
            return type == .directory
        }
    }
}

extension PathExpression {
    /// An expression anchored where it is evaluated (`.relative`) with
    /// pattern syntax, against the components below that anchor: no URLs or
    /// anchors built per call. Nil when only the general route applies.
    func matches(
        componentsBelowAnchor components: [String],
        type: PathSegmentType
    ) -> Bool? {
        guard case .relative = anchor, !pattern.isConcrete else {
            return nil
        }

        guard terminalHintMatches(type: type) else {
            return false
        }

        let prefix = pattern.staticPrefixStrings

        guard components.count >= prefix.count,
              components.prefix(prefix.count).elementsEqual(prefix)
        else {
            return false
        }

        return scanPattern.matches(
            Array(components.dropFirst(prefix.count))
        )
    }
}
