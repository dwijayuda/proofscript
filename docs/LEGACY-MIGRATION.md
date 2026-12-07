# Legacy snapshot and transition

Original repository: dwijayuda/proofscript
Original main commit: 41ab9662afd9e2c121bc8b6ccf4bd48fc5f711f6
Original root Git tree: 50298d9793c67156fca6b1521d069d8e2a0097d3

The entire previous tracked tree is mounted at legacy/ by its existing Git tree SHA. All 272 original top-level entries, dotfiles, GitHub workflows, source, tests, binaries or references, reports, evidence, package manifests and prior legacy directory retain their original paths relative to that snapshot. The previous legacy/kernel-k3tb-v71 is now legacy/legacy/kernel-k3tb-v71. The root license is copied unchanged for discoverability; original also remains in legacy/. Git history, other branches, releases and tags are not rewritten. Untracked files are not part of Git and cannot be archived by this operation.

The old npm/TypeScript monorepo, PSKernel/K3-TB and previous source specifications remain historical; they are not dependencies or normative specifications for Option B. See legacy/STATUS.md, legacy/README.md and legacy/docs/ for previous progress and claim boundaries. Legacy status records build and regression gates, but these are historical observations, not tests of the relocated tree or evidence for the new design.

Old root .github workflows are archived, so they no longer run as root workflows. Root npm build commands no longer apply. Legacy relative-path builds may be attempted from legacy/; scripts with repository-root assumptions and historical CI may require adjustments. No claim is made that archived builds work after relocation. Use the original commit for exact historical root layout. Existing tags/releases and published npm artifacts are unchanged.

Potential donors: contract/obligation diagnostics, negative corpora, regression fixtures, state models, CLI/LSP usability lessons and trust-boundary manifests. Port only after independent review and new semantics/proof tests. Avoid carrying old kernel/frontend architecture or historical assurance claims into the active project.

Integrity check: git rev-parse HEAD:legacy should equal the original tree SHA above. git diff --exit-code 41ab9662afd9e2c121bc8b6ccf4bd48fc5f711f6^{tree} HEAD:legacy should show no differences. This tests archived content/modes, not runtime behavior.
