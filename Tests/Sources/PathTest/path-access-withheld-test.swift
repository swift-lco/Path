import Foundation
@_spi(Testing) import Path
import PathParsing

/// A recursive authorized scan leaves out paths a deny rule covers instead of
/// failing: the rest of the tree is still listed, and authorizing a denied
/// path directly stays denied.
func test_path_access_scan_withholds_denied() throws {
    let fileManager = FileManager.default
    let root = fileManager.temporaryDirectory
        .appendingPathComponent(
            "PathWithheld-\(UUID().uuidString)",
            isDirectory: true
        )

    defer {
        try? fileManager.removeItem(
            at: root
        )
    }

    let files = [
        "notes.md",
        "audio/take.wav",
        "archive/deep/nested/server.key",
        "archive/deep/signing.pem",
        "archive/deep/readme.txt",
    ]

    for file in files {
        let url = root.appendingPathComponent(
            file
        )
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("x".utf8).write(
            to: url
        )
    }

    let controller = PathAccessController.project(
        scope: try PathAccessScope(
            root: root
        )
    )
    let specification = try ParsedPathScan.specification(
        includes: [
            "**",
        ]
    )

    let result = try controller.scans.authorized(
        specification
    )
    let listed = Set(
        result.matches.map {
            $0.presentationPath
        }
    )

    for expected in [
        "notes.md",
        "audio/take.wav",
        "archive/deep/readme.txt",
    ] {
        try expect(
            listed.contains { $0.hasSuffix(expected) },
            "allowed path listed: \(expected) in \(listed.sorted())"
        )
    }

    try expect(
        !listed.contains { $0.hasSuffix(".key") || $0.hasSuffix(".pem") },
        "denied paths are not listed: \(listed.sorted())"
    )
    do {
        _ = try controller.authorize(
            "archive/deep/nested/server.key"
        )
        throw PathTestError.failed(
            "authorizing a denied path directly unexpectedly succeeded"
        )
    } catch PathAccessError.denied {
    }
}

/// An access-controlled walk prunes a subtree a component deny rule covers
/// (never listing it), leaves out other denied entries, and reports both
/// with the rule's reason.
func test_path_access_walk_reports_withheld() throws {
    let fileManager = FileManager.default
    let root = fileManager.temporaryDirectory
        .appendingPathComponent(
            "PathWalkWithheld-\(UUID().uuidString)",
            isDirectory: true
        )

    defer {
        try? fileManager.removeItem(
            at: root
        )
    }

    for file in [
        "Sources/main.swift",
        "env/keys/secret.txt",
        "Sources/signing.pem",
    ] {
        let url = root.appendingPathComponent(
            file
        )
        try fileManager.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("x".utf8).write(
            to: url
        )
    }

    let scope = try PathAccessScope(
        root: root
    )
    .withPolicy(
        PathAccessPolicy.defaults.workspace.prepending(
            [
                .denyComponent(
                    "env",
                    reason: "Secrets."
                ),
            ]
        )
    )
    let report = try PathAccessController.project(
        scope: scope
    )
    .scans
    .walk(
        configuration: .init(
            emitDirectories: false
        )
    )

    let listed = report.entries.map(\.url.lastPathComponent)
    let held = report.held.map {
        ($0.entry.url.lastPathComponent, $0.reason)
    }

    try expect(
        listed == ["main.swift"],
        "only allowed files listed: \(listed)"
    )
    try expect(
        held.count == 2
            && held.contains { $0.0 == "env" && $0.1 == .withheld("Secrets.") }
            && held.contains { $0.0 == "signing.pem" },
        "env pruned and the key left out, both reported: \(held)"
    )

    let controller = PathAccessController.project(
        scope: scope
    )
    let sources = try controller.scans.walk(
        from: root.appendingPathComponent("Sources"),
        configuration: .init(
            emitDirectories: false
        )
    )

    try expect(
        sources.entries.map(\.url.lastPathComponent) == ["main.swift"]
            && sources.held.map(\.entry.url.lastPathComponent) == ["signing.pem"],
        "a walk from a directory inside the root keeps the root's policy: \(sources)"
    )

    let inside = try controller.scans.walk(
        from: root.appendingPathComponent("env/keys")
    )

    try expect(
        inside.entries.isEmpty
            && inside.held.map(\.reason) == [.withheld("Secrets.")],
        "a walk starting inside a denied subtree reads nothing and says why: \(inside)"
    )
}
