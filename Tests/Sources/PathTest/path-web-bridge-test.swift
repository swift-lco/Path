import FileTypes
import Path
import PathWeb
import URI

func test_path_web_bridge() throws {
    let page = StandardPath(
        ["docs", "getting started", "index"],
        filetype: try AnyFileType(filename: "x.html")
    )

    try expect(
        URI.Path(page).raw == "/docs/getting%20started/index.html",
        "root path, filetype on the last segment, segments encoded"
    )
    try expect(
        URI.Path(page, as: .relative).raw == "docs/getting%20started/index.html",
        "relative path"
    )
    try expect(
        URI.Path(page, filetype: false).raw == "/docs/getting%20started/index",
        "filetype left out"
    )
    try expect(
        URI.Path(StandardPath()).raw == "/",
        "empty standard path is the root"
    )
    try expect(
        URI.Path(StandardPath(), as: .relative).raw == "",
        "empty relative path is empty"
    )

    let plain = StandardPath(["a b", "c"])

    try expect(
        StandardPath(normalizing: URI.Path(plain)) == plain,
        "StandardPath -> URI.Path -> StandardPath is the identity"
    )
    try expect(
        StandardPath(normalizing: try URI.Path("/a//b/./c/../d/")).segments.map(\.value) == ["a", "b", "d"],
        "coming back normalizes: empty and dot segments go"
    )
    try expect(
        StandardPath(normalizing: try URI.Path("/a%2Fb")).segments.map(\.value) == ["a", "b"],
        "a decoded '/' splits instead of trapping"
    )

    try expect(
        URI.Reference.local(page, query: .version("1.2")).raw == "/docs/getting%20started/index.html?v=1.2",
        "versioned local reference"
    )
    try expect(
        URI.Reference.local(StandardPath(["a:b"]), as: .relative).raw == "./a:b",
        "relative reference with a colon stays a path"
    )

    let origin = try URI.Origin("https://example.com")

    try expect(
        origin.uri(path: page).raw == "https://example.com/docs/getting%20started/index.html",
        "standard path on an origin"
    )
    try expect(
        origin.uri(path: StandardPath()).raw == "https://example.com/",
        "empty standard path on an origin is the root"
    )
}
