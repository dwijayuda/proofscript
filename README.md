# ProofScript

**Lean-native verified software construction — Option B.**

ProofScript is a proposed restricted executable dialect of Lean 4, with full Lean available for specifications and proofs. Its purpose is to enable humans and AI agents to build portable software with explicit, machine-checkable correctness evidence, eventually including foundational software infrastructure.

Current phase: **theory-first research and foundational Lean formalization (review branch)**. The previous implementation is preserved exactly in [legacy/](legacy/). No new implementation has started.

## Research direction: transpiler first

Investigate one Lean-compatible source (.ps or .lean) emitting ordinary source modules in Lean, C, Rust, JavaScript, Python, C++ and PHP, with a shared typed core and explicit per-target assurance. Lean/C are proposed initial assurance targets; early emitters may be experimental. The exact .ps workflow, target order and proof strategy remain design decisions to test after approval.

## Formal theory (read first on this branch)

T0 and T1 approved; T2 implementation CI passed at 25eae0b. Read [T2 research](docs/T2-RESEARCH.md), [T2 verification](docs/T2-VERIFICATION.md), and [handoff](docs/STAGE-HANDOFF.md). T2 owner approval pending after exact final CI; no T3 authorization. Read [T0 review](docs/T0-REVIEW.md), [v0.2 specification](docs/FORMAL-THEORY-V0.2.md), [theorem inventory](docs/T0-THEOREM-INVENTORY.md) and [handoff](docs/STAGE-HANDOFF.md). The old v0.1 is retained for context. The prior Lake manifest blocker was resolved in T1.

- [Formal theory design](docs/FORMAL-THEORY.md)
- [Mathematical literature review](docs/FORMAL-THEORY-LITERATURE.md)
- [Theory gates and verification status](docs/THEORY-GATES.md)
- [Lean foundation](ProofScript/Theory/Foundation.lean)
- [Translation and validation](ProofScript/Theory/Translation.lean)
- [Toy compiler example](ProofScript/Theory/Example.lean)

This branch contains initial theorem drafts and a toy stack-machine translation, not a production compiler. Lean 4.36.0 is pinned; T1 build/axiom evidence is documented, and later stage obligations remain unfulfilled. Production implementation remains unauthorized.

## Recommended architecture

- [Architecture decision](docs/ARCHITECTURE-DECISION.md): proof-producing Lean extraction, shared Core, compositional certified canonical emitters and exact-text checking, with optional independent translation validation and Wasm deployment.
- [Proof pipeline](docs/PROOF-PIPELINE.md): theorem composition, canonical byte checker and evidence boundaries.
- [Architecture evidence review](docs/ARCHITECTURE-EVIDENCE-REVIEW.md): primary literature and reuse-first evaluation.
- [Architecture acceptance](docs/ARCHITECTURE-ACCEPTANCE.md): decision criteria and falsifiable hypotheses.

This is the recommended D0 baseline, pending owner review; implementation remains unauthorized. Go is an explicit additional target. No dependency has been chosen.

## Earlier semantic architecture research

- [Semantic architecture](docs/SEMANTIC-ARCHITECTURE.md) — compare shared semantic core, verified emitters, independent target reification and WASM deployment.
- [WASM equivalence research](docs/WASM-EQUIVALENCE-RESEARCH.md) — conditions, limitations and alternative witness paths.
- [Equivalence calculus](docs/EQUIVALENCE-CALCULUS.md) — formal proof composition, certificates and trust policy.
- [Architecture research sources](docs/ARCHITECTURE-RESEARCH-SOURCES.md) — primary references and reuse candidates.
- [Semantic research gates](docs/SEMANTIC-RESEARCH-GATES.md) — falsifiable future comparisons, no implementation authorized.

The earlier reverse-reification-first candidate is retained for comparison. The recommended default now uses compositional canonical emission with exact artifact checking; independent reverse reification remains optional for optimized or alternative output. WASM remains an optional witness and deployment target.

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

The new research refines the early roadmap, not the adopted Lean-native foundation. The current milestone is foundational theory review; do not start production implementation until separately authorized. Prioritize the smallest end-to-end slice and compare against ordinary Lean with libraries. No new compiler, runtime or proof guarantees are claimed. Historical npm and PSKernel artifacts are not active project dependencies.

## License

See [LICENSE](LICENSE), copied unchanged from the preserved snapshot.


Latest T2 review: [adversarial strengthening report](docs/T2-ADVERSARIAL-REVIEW.md) adds supported-pass composition, availability, decoded result guarantees, checker completeness and checked N17/N18 examples. Implementation CI passed at cd5d426. Final exact-head CI and owner approval required before T3.


Latest T3: T0–T2 approved. [T3 research](docs/T3-RESEARCH.md) and [T3 verification](docs/T3-VERIFICATION.md) document machine-checked normalized witness theory, structural toy compilation, safety and canonical checker. Implementation CI passed at 12e14d8. Final exact-head CI and owner approval required before T4. No real target semantics or production code.


Latest T4: T0–T3 approved. [T4 research](docs/T4-RESEARCH.md), [T4 verification](docs/T4-VERIFICATION.md) and [typed Core](ProofScript/Theory/Core.lean). Implementation CI passed at fe8252a. Minimal scalar Core and explicit manual correspondence to actual Lean declarations; no automatic extraction or target semantics. Final exact-head CI and owner approval required before T5a.


Latest T5a: T0–T4 approved. [C11 scalar semantics](ProofScript/Theory/C11.lean), [T5a research](docs/T5A-RESEARCH.md), [T5a verification](docs/T5A-VERIFICATION.md). Implementation CI passed at c281a1c. Independent restricted C11 model, primitive proofs and real C finite conformance; no actual Core-to-C translation or emitted files. Final exact-head CI and owner approval required before T5b.


Latest T5b: T0–T5a approved. [Restricted ES2025 semantics](ProofScript/Theory/ES2025.lean), [T5b research](docs/T5B-RESEARCH.md), [T5b verification](docs/T5B-VERIFICATION.md). Implementation CI passed at baec2ed. Constructive binary64 exactness, unsigned normalization, primitive bridges and actual Node probes. No JS emitter or actual source artifact proof. Final exact-head CI and owner approval required before T5c.


Latest T5c: T0–T5b approved. [Wasm1 scalar semantics](ProofScript/Theory/Wasm1.lean), [T5c research](docs/T5C-RESEARCH.md), [T5c verification](docs/T5C-VERIFICATION.md). Strengthened implementation verified at 9df99e7d, 45 named theorems, actual Wasm fixtures in three V8 modes. No actual translation, full Wasm fidelity or binary artifact guarantee. Final review-head CI and explicit T5c approval required before T6.


Latest T6: T0–T5c approved. [Certified multi-target AST translation](ProofScript/Theory/Certified.lean), [research](docs/T6-RESEARCH.md), [verification](docs/T6-VERIFICATION.md). Implementation/tests verified at 3ff7497. All eleven portable Core constructors translated to C11, ES2025 and Wasm1 ASTs with structural preservation, nonvacuity and normalized observation agreement; actual named source correspondence and property transfer. 46 new theorems and 60,768 differential comparisons. No verified text/byte emission or production CLI; final review-head CI and T6 owner approval required before T7.


Latest T7: T0–T6 approved. [Canonical artifact theory](ProofScript/Theory/Artifact.lean), [research](docs/T7-RESEARCH.md), [verification and replay](docs/T7-VERIFICATION.md). First exact implementation CI and strengthened PR verified. 37 new theorems, 18 actual emitted C/JS/Wasm artifacts with exact manifests, independent kernel replay of restricted modeled grammar and source correspondence, 19 mutation cases and 39,879 emitted-file runtime comparisons. C/JS external parser correspondence conditional; Wasm restricted grammar proof, not full parser or native theorem. Final review-head CI and explicit T7 approval required before T8. No production CLI.
