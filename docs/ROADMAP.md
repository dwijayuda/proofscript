# Development roadmap and acceptance gates

> 2026-12-08 research refinement: see [pre-implementation review](PREIMPLEMENTATION-REVIEW.md), [transpiler-first proposal](TRANSPILER-FIRST.md) and [experiment gates](EXPERIMENTS.md). D0 is documentation only. The candidate pilot explores early multi-target emission with Lean/C as initial assurance priorities; implementation and exact target order await design approval. This refines the earlier C-first implementation sequence, not the adopted Option B foundation.

All milestones are proposed, not completed. Execute in dependency order; no calendar estimates. Each milestone ends with reproducible tests, explicit trust boundaries, reviewable proof statements and a decision on remaining gaps. Do not begin systems work before the core pipeline is credible.

| Stage | Deliverable | Exit gate |
|---|---|---|
| 0 | Research and v0 specification; pinned Lean/Lake package; ADRs | review supported grammar/types/semantics, baseline alternatives, trust policy and concrete test corpus |
| 1 | Typed core and Lean reference semantics | type/evaluation properties checked by Lean; examples and negative tests; no placeholder proofs |
| 2 | Lean-native admission and checked lowering | dependency closure checks; reject unsupported/unsafe/partial/extern/axiom misuse; demonstrate source/core correspondence |
| 3 | Minimal C backend | defined C subset and source-level refinement theorem or per-artifact validation for all advertised constructs; differential test compiled C vs reference |
| 4 | Evidence/CLI and CI | reproducible Lake builds, machine-readable diagnostics, manifests, independent verification and adversarial negative tests; distinguish native compiler assumptions |
| 5 | Practical pilot and benchmark | small useful library (e.g. bounded arithmetic, binary codec or state machine); compare full Lean extension and conventional C/Rust with identical specs |
| 6 | Expand executable core | one feature at a time, proof/validation and cross-target gates; arrays, loops, error handling then memory/effects |
| 7 | Additional targets | WASM, then Rust/JS only with target semantics and independent use case; reject unsupported features |
| 8 | Systems profile | memory/ABI/FFI and hardware model; standalone allocator or bare-metal demo with explicit trust boundary |
| 9 | Self-hosting experiment | implement a small ProofScript compiler or C-subset compiler in ProofScript, compare stage outputs and prove defined semantic preservation |
| 10 | Ecosystem | verified runtime, libraries, assembler/linker, kernel/drivers as separate projects with hardware assumptions; no promise of full stack verification |

## First implementation sprint
1. Select and pin a supported Lean release based on actual compatibility checks; create lakefile.lean or lakefile.toml, lean-toolchain and minimal package. Use ordinary Lean files, not custom grammar.
2. Write Core.Types, Core.Expr, Core.Semantics, Core.Eval and test corpus (boolean logic, U32 wraparound, branching, function calls).
3. Prove reference evaluator properties; use concrete negative cases (overflow assumptions, wrong typing, unmodeled calls, hidden dependency and proof placeholders).
4. Prototype a checked surface declaration and source mapping; define proof obligations for lowering before adding more syntax.
5. Create fresh root CI for Lake build, proof policy checks and negative tests. Historical workflows stay archived and are not active.
6. Review against the library-only/full-Lean baseline. Stop and simplify if the dialect provides no measurable benefit.

## AI-agent benchmarks
Compare equivalent tasks, specs, model/tool budget, toolchain and evaluation protocol. Record verified task success, proof repair attempts, elapsed/token cost, invalid code rates, escaped errors, unsupported cases and build performance. Use held-out tasks and repeated trials. Compare ordinary Lean with same proof tooling, ProofScript restricted profile, and conventional languages where fair. Canonical executable patterns and machine-readable errors are hypotheses, not proven AI advantages. Expose typed AST and dependency/proof-obligation graph with stable IDs, source ranges and repair diagnostics; do not add graph infrastructure before a working compiler pipeline.

## Review and scope control
Keep stages small, open reviewable changes, require evidence for claims, and distinguish proposed vs implemented vs independently verified. Prioritize one complete C example over many incomplete targets. Reuse legacy work only by isolated, reviewed port with new proof/semantics evidence; do not inherit legacy percentages, gate names, certificate assumptions or product readiness claims.
