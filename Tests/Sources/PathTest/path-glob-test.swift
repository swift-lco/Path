import Foundation
@_spi(Testing) import Path

/// Component globs (`*`, `?`, `[…]`, `[!…]`) and the default policy's
/// `.env.*` rule, which matches below the root without building URLs.
func test_path_component_globs() throws {
    let cases: [(String, String, Bool)] = [
        ("*.swift", "main.swift", true),
        ("*.swift", "main.swiftx", false),
        ("*.swift", ".swift", true),
        (".env.*", ".env.local", true),
        (".env.*", ".env", false),
        ("file?.txt", "file1.txt", true),
        ("file?.txt", "file12.txt", false),
        ("[abc]x", "bx", true),
        ("[abc]x", "dx", false),
        ("[a-c]1", "b1", true),
        ("[!a]x", "ax", false),
        ("[!a]x", "bx", true),
        ("a*b*c", "aXbYc", true),
        ("a*b*c", "aXbY", false),
        ("*", "", true),
        ("a.b", "aXb", false),
        ("[x", "[x", true),
    ]

    for (pattern, candidate, expected) in cases {
        let compiled = PathPattern(
            [.componentPattern(pattern)],
            terminalHint: .unspecified
        )
        try expect(
            compiled.matches([candidate]) == expected,
            "\(pattern) against \(candidate) should be \(expected)"
        )
    }

    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent(
            "PathGlob-\(UUID().uuidString)",
            isDirectory: true
        )
    try FileManager.default.createDirectory(
        at: root,
        withIntermediateDirectories: true
    )
    defer {
        try? FileManager.default.removeItem(at: root)
    }

    let scope = try PathAccessScope(
        root: root
    )

    for (path, allowed) in [
        ("config/.env.production", false),
        (".env.local", false),
        ("Sources/env.swift", true),
        ("Sources/main.swift", true),
        ("keys/server.pem", false),
    ] {
        let descendant = try DescendantPath(
            StandardPath(fileURL: root.appendingPathComponent(path), terminalHint: .file, inferFileType: true),
            from: scope.root
        )
        try expect(
            scope.evaluate(descendant, type: .file).isAllowed == allowed,
            "workspace policy on \(path) should allow: \(allowed)"
        )
    }
}
