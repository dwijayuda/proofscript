# ProofScript

**Lean-native verified software construction — Option B.**

ProofScript is a proposed restricted executable dialect of Lean 4, with full Lean available for specifications and proofs. Its purpose is to enable humans and AI agents to build portable software with explicit, machine-checkable correctness evidence, eventually including foundational software infrastructure.

Current phase: **pre-implementation research and design**. The previous implementation is preserved exactly in [legacy/](legacy/). No new implementation has started.

## Research direction: transpiler first

Investigate one Lean-compatible source (.ps or .lean) emitting ordinary source modules in Lean, C, Rust, JavaScript, Python, C++ and PHP, with a shared typed core and explicit per-target assurance. Lean/C are proposed initial assurance targets; early emitters may be experimental. The exact .ps workflow, target order and proof strategy remain design decisions to test after approval.

## Semantic architecture research (read first)

- [Semantic architecture](docs/SEMANTIC-ARCHITECTURE.md) — compare shared semantic core, verified emitters, independent target reification and WASM deployment.
- [WASM equivalence research](docs/WASM-EQUIVALENCE-RESEARCH.md) — conditions, limitations and alternative witness paths.
- [Equivalence calculus](docs/EQUIVALENCE-CALCULUS.md) — formal proof composition, certificates and trust policy.
- [Architecture research sources](docs/ARCHITECTURE-RESEARCH-SOURCES.md) — primary references and reuse candidates.
- [Semantic research gates](docs/SEMANTIC-RESEARCH-GATES.md) — falsifiable future comparisons, no implementation authorized.

The preferred research candidate uses independently checked target-to-core semantic bridges, with WASM as an optional formal witness and shared deployment mode. This is not yet a final architecture selection or proven optimality claim.

## Read in order

- [Pre-implementation review](docs/PREIMPLEMENTATION-REVIEW.md) — audit and alternatives
- [Transpiler-first proposal](docs/TRANSPILER-FIRST.md) — product, pipeline and workflow
- [Portable core candidate](docs/PORTABLE-CORE.md) — initial semantic scope
- [Target matrix](docs/TARGET-MATRIX.md) — interoperability and target hazards
- [Assurance architecture](docs/ASSURANCE.md) — evidence and trust boundaries
- [Related work review](docs/RELATED-WORK-REVIEW.md) — focused research with sources
- [Experiments and decision gates](docs/EXPERIMENTS.md) — proposed development after design approval

## Foundational decisions and long-term plans

- [Option B](docs/OPTION-B.md)
- [Core semantics and verification](docs/CORE-AND-VERIFICATION.md)
- [Roadmap](docs/ROADMAP.md)
- [Bootstrapping and self-hosting](docs/BOOTSTRAPPING.md)
- [Research agenda](docs/RESEARCH.md)
- [Legacy migration](docs/LEGACY-MIGRATION.md)

The new research refines the early roadmap, not the adopted Lean-native foundation. The current milestone is D0 documentation review; do not start implementation until authorized. Prioritize the smallest end-to-end slice and compare against ordinary Lean with libraries. No new compiler, runtime or proof guarantees are claimed. Historical npm and PSKernel artifacts are not active project dependencies.

## License

See [LICENSE](LICENSE), copied unchanged from the preserved snapshot.
