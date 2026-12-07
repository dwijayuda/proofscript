# Architecture decision experiments (planning only)

> Latest D0 recommendation: [ARCHITECTURE-DECISION](ARCHITECTURE-DECISION.md) and [PROOF-PIPELINE](PROOF-PIPELINE.md) refine the earlier candidate: proof-producing source extraction, compositional certified canonical emission plus exact-text checking by default; independent reification and WASM witness optional. See [acceptance criteria](ARCHITECTURE-ACCEPTANCE.md). Earlier alternatives remain research comparisons. No implementation authorized.

D0 remains research/documentation. The following are research questions and future falsifiable experiments, not instructions to start coding now. No new implementation or dependency selected.

## Questions for decision review
- Does ordinary Lean + restricted library/attribute suffice? Compare shallow source reification against deep-by-construction with generated Lean callable definitions. Which establishes correspondence with actual user program at lower proof/UX cost?
- Can target-subset reifiers be simpler than verified emitters? Which proof obligations are shared and which unavoidable?
- Is Wasm or typed bitvector expression IR the more economical proof hub for scalar pure programs? Consider structural identity, solver automation, parsing, runtime and trust boundaries.
- Can we reuse Trust-Lean or VeIR without increasing scope/TCB? Do not duplicate existing systems unless measured gaps justify it.
- Which target proof model is defensible and useful? Favor proof of C subset with CompCert-compatible semantics where practical; no need for full ISO C/C++ or arbitrary dynamic languages.

## Common benchmark design
Use same functions and specs across candidates: U32 wrap add/sub, unsigned compare, bool branch, acyclic composed calls, later checked arithmetic and tagged results. Include max/zero, near sign bit, branch evaluation, identifier collisions, invalid host inputs, altered source, changed helper, hidden extern and bad axiom. Include deliberately equivalent alternative target code and deliberately inequivalent mutants. Test runtime resource failures separately. Exact artifact hashes, versions, profile and assumptions mandatory. No results yet.

## Compare three architecture prototypes after approval
A direct verified emitter: Lean/Core -> target AST -> checked bytes. Prove semantic theorem for each rule and compose.
B checked reification: independently parse emitted source into restricted target AST -> bitvector semantic IR. Use sound structural normalization and/or proof-producing SAT. Evaluate proof effort for actual source bridge and exact text binding.
C Wasm witness: same target ASTs -> restricted Wasm semantics, separately Core -> Wasm. Compare byte identity only if exact encoder and both source bridges justified; otherwise compare formal behaviors. Also evaluate stock compiler differential tests and single-module wrapper deployment separately.
A plain Lean library or existing framework is the baseline for all. Select architecture minimizing measured maintenance/TCB for equal guarantee and capability, not a preconceived winner.

## Required evidence
Record trusted code by category (kernel, Lean compiler/reflection, parsers, runtime, external compiler, semantic model assumptions); proof/replay latency, theorem/validator scope, source bytes binding, counterexamples, proof coverage, reject rate, runtime dependencies, artifact sizes, performance and code/readability. Report human proof effort and extra cost per target. Use same code, inputs and proof guarantees across comparisons. Never compare a tested backend against proved one as if both equivalent.
Decision gates: source-to-model link cannot be bypassed; actual emitted bytes covered or limitation explicit; all claimed equivalence proofs replay under documented TCB; mutants rejected; no unsupported feature silently admitted; unknown not proof. A target may be dropped. Do not implement new language features while evaluating proof architecture.

## Provisional ranking, conditional
Best for source portability: shared semantic core + checked per-target bridges, initially scalar symbolic proof or verified emitter, whichever cheaper. Best for one executable distributed to multiple hosts: verified/validated Wasm module + checked bindings. Best for strongest native assurance: verified backend and existing verified compiler with justified interfaces. Stock WASM equality is supplementary, not source proof. All claims conditional, no measured optimality yet.

## Next discussion
Approve or revise semantic architecture, exact proof policy (kernel-only vs compiler-trusted reflection), source representation, and chosen candidate comparison. Until approval, keep this documentation-only phase.
