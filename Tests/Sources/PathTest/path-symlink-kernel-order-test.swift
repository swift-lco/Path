import Foundation
@_spi(Testing) import Path

/// Security scan 2026-12-12, F1: a link target such as `s/../Y` was collapsed as
/// text to `<dir>/Y`, while the kernel follows `s` first and lands next to its
/// target. plans/code/io/issues/security/2026-12-12-symlink-destination-lexical.md
func test_symlink_destination_kernel_order() throws {
    let fileManager = FileManager.default
    let base = fileManager.temporaryDirectory
        .appendingPathComponent(
            "PathKernelOrder-\(UUID().uuidString)",
            isDirectory: true
        )

    defer {
        try? fileManager.removeItem(
            at: base
        )
    }

    let root = base.appendingPathComponent("root", isDirectory: true)
    let outside = base.appendingPathComponent("outside", isDirectory: true)

    for directory in [
        root.appendingPathComponent("x"),
        root.appendingPathComponent("inner/deep"),
        root.appendingPathComponent("inner/Library"),
        outside.appendingPathComponent("Documents"),
        outside.appendingPathComponent("Library"),
    ] {
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    try Data("secret".utf8).write(to: outside.appendingPathComponent("Library/credentials"))
    try Data("ok".utf8).write(to: root.appendingPathComponent("inner/Library/ok"))

    func link(_ name: String, _ target: String) throws {
        try fileManager.createSymbolicLink(
            atPath: root.appendingPathComponent(name).path,
            withDestinationPath: target
        )
    }

    try link("x/s", outside.appendingPathComponent("Documents").path)
    try link("a", "x/s/../Library/credentials")
    try link("b", "x/s/../Library/new-file")
    try link("x/t", "../inner/deep")
    try link("c", "x/t/../Library/ok")

    // What the old code relied on. On this toolchain Foundation follows the link
    // when the whole path exists, and collapses `..` as text when it does not: a
    // file about to be created through `b` was checked at the wrong place.
    let existing = root.appendingPathComponent("x/s/../Library/credentials").standardizedFileURL.path
    let missing = root.appendingPathComponent("x/s/../Library/new-file").standardizedFileURL.path
    try expect(
        existing.hasSuffix("/outside/Library/credentials"),
        "standardizedFileURL of an existing path follows links: \(existing)"
    )
    print("standardizedFileURL of a missing path: \(missing)")

    let controller = PathAccessController.project(
        scope: try PathAccessScope(
            root: root
        )
    )

    for name in ["a", "b"] {
        do {
            _ = try controller.authorize(name)
            throw PathTestError.failed("\(name) must be refused: its link leaves the root")
        } catch let error as PathSandboxError {
            guard case .symlinkEscapesRoots = error else {
                throw PathTestError.failed("\(name): expected symlinkEscapesRoots, got \(error)")
            }
        }
    }

    let inside = try controller.authorize("c")
    try expect(
        inside.followed.last?.path.presentingRelative(filetype: false) == "inner/Library/ok",
        "a link through an inside link and .. lands where the kernel does: \(inside.followed)"
    )

    let read = try String(contentsOf: root.appendingPathComponent("c"), encoding: .utf8)
    try expect(read == "ok", "the kernel agrees")
}
