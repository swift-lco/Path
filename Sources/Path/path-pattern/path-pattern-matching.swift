import Foundation

public extension PathPattern {
    func matches(
        _ path: StandardPath
    ) -> Bool {
        matches(pathComponents(from: path))
    }

    func matches(
        _ url: URL
    ) -> Bool {
        matches(
            StandardPath(
                fileURL: url,
                terminalHint: terminalHint,
                inferFileType: terminalHint == .file
            )
        )
    }

    func matches(
        _ components: [String]
    ) -> Bool {
        Self.match(
            pattern: self.components,
            input: components,
            patternIndex: 0,
            inputIndex: 0
        )
    }

    private func pathComponents(
        from path: StandardPath
    ) -> [String] {
        var values = path.segments.map(\.value)

        if let filetype = path.filetype {
            if let last = values.popLast() {
                values.append(last + filetype.component)
            } else {
                values.append(filetype.component)
            }
        }

        return values
    }

    private static func match(
        pattern: [PathPatternComponent],
        input: [String],
        patternIndex: Int,
        inputIndex: Int
    ) -> Bool {
        if patternIndex == pattern.count {
            return inputIndex == input.count
        }

        let component = pattern[patternIndex]

        switch component {
        case .recursive:
            if patternIndex == pattern.count - 1 {
                return true
            }

            for nextInput in inputIndex...input.count {
                if match(
                    pattern: pattern,
                    input: input,
                    patternIndex: patternIndex + 1,
                    inputIndex: nextInput
                ) {
                    return true
                }
            }

            return false

        case .any:
            guard inputIndex < input.count else {
                return false
            }

            return match(
                pattern: pattern,
                input: input,
                patternIndex: patternIndex + 1,
                inputIndex: inputIndex + 1
            )

        case .literal(let literal):
            guard inputIndex < input.count,
                  input[inputIndex] == literal else {
                return false
            }

            return match(
                pattern: pattern,
                input: input,
                patternIndex: patternIndex + 1,
                inputIndex: inputIndex + 1
            )

        case .componentPattern(let patternString):
            guard inputIndex < input.count,
                  matchComponentPattern(
                    patternString,
                    candidate: input[inputIndex]
                  ) else {
                return false
            }

            return match(
                pattern: pattern,
                input: input,
                patternIndex: patternIndex + 1,
                inputIndex: inputIndex + 1
            )
        }
    }

    /// A glob over one component: `*` any run, `?` one character,
    /// `[abc]`, `[a-z]`, `[!x]` a class; everything else literal. Matched
    /// directly, without compiling a regular expression per call.
    static func matchComponentPattern(
        _ pattern: String,
        candidate: String
    ) -> Bool {
        let p = Array(pattern)
        let s = Array(candidate)
        var pi = 0
        var si = 0
        var star = -1
        var mark = 0

        while si < s.count {
            if pi < p.count, p[pi] == "*" {
                star = pi
                mark = si
                pi += 1
                continue
            }

            if pi < p.count, let next = single(p, at: pi, matching: s[si]) {
                pi = next
                si += 1
                continue
            }

            if star >= 0 {
                pi = star + 1
                mark += 1
                si = mark
                continue
            }

            return false
        }

        while pi < p.count, p[pi] == "*" {
            pi += 1
        }

        return pi == p.count
    }

    /// The pattern position after one character at `index` matching
    /// `character`, or nil.
    private static func single(
        _ p: [Character],
        at index: Int,
        matching character: Character
    ) -> Int? {
        switch p[index] {
        case "?":
            return index + 1

        case "[":
            var k = index + 1
            let negated = k < p.count && p[k] == "!"

            if negated {
                k += 1
            }

            guard let close = p[k...].firstIndex(of: "]") else {
                // No class: a literal bracket.
                return character == "[" ? index + 1 : nil
            }

            var found = false
            var j = k

            while j < close {
                if j + 2 < close, p[j + 1] == "-" {
                    if p[j] <= character, character <= p[j + 2] {
                        found = true
                    }
                    j += 3
                } else {
                    if p[j] == character {
                        found = true
                    }
                    j += 1
                }
            }

            return found != negated ? close + 1 : nil

        default:
            return p[index] == character ? index + 1 : nil
        }
    }
}
