extension PathAccessPolicy {
    /// The deny rule that covers `directory` and everything below it, if
    /// one does: a `component` rule matches every descendant too, and no
    /// allow rule before it could re-admit one (rules apply first-match).
    /// A walk may then skip the subtree without listing it.
    func subtreeDenial(
        of directory: DescendantPath
    ) -> PathAccessRule? {
        for rule in rules {
            if rule.decision.isAllowed {
                return nil
            }

            if case .component = rule.matcher,
               rule.matches(
                   directory,
                   type: .directory
               ) {
                return rule
            }
        }

        return nil
    }
}

public extension PathAccessScope {
    /// Holds back subtrees a deny rule covers, with the rule's reason.
    var walkPolicy: PathWalkPolicy {
        let scope = self
        return PathWalkPolicy { entry in
            guard let path = scope.descendant(of: entry),
                  let rule = scope.policy.subtreeDenial(of: path)
            else {
                return nil
            }

            return .withheld(
                rule.reason ?? rule.matcher.summary
            )
        }
    }
}

extension PathAccessScope {
    /// `entry` below the root; nil for the root itself.
    func descendant(
        of entry: PathWalkEntry
    ) -> DescendantPath? {
        guard let path = try? DescendantPath(
            entry.absolutePath,
            from: root
        ),
        !path.relative.segments.isEmpty else {
            return nil
        }

        return path
    }
}

public extension PathAccessController.ScanAPI {
    /// Every entry under a root the policy allows. Subtrees a deny rule
    /// covers are held back during the walk (never listed); other denied
    /// entries are left out afterwards. Both are reported in `held` as
    /// `.withheld`, with the rule's reason.
    func walk(
        rootIdentifier: PathAccessRootIdentifier? = nil,
        configuration: PathWalkConfiguration = .init()
    ) throws -> PathWalkReport {
        let root = try controller.root(
            identifier: rootIdentifier
        )
        let scope = root.scope

        let report = try PathWalker(
            root: root.rootURL,
            configuration: configuration,
            policy: scope.walkPolicy
        )
        .report()

        var entries: [PathWalkEntry] = []
        var held = report.held

        for entry in report.entries {
            guard let path = scope.descendant(of: entry) else {
                // The root itself.
                entries.append(entry)
                continue
            }
            let evaluation = scope.evaluate(
                path,
                type: entry.type
            )

            if evaluation.isAllowed {
                entries.append(entry)
            } else {
                held.append(
                    .init(
                        entry: entry,
                        reason: .withheld(
                            evaluation.matchedRule.map {
                                $0.reason ?? $0.matcher.summary
                            }
                        )
                    )
                )
            }
        }

        return .init(
            entries: entries,
            held: held.sorted {
                $0.entry.url.path < $1.entry.url.path
            }
        )
    }
}
