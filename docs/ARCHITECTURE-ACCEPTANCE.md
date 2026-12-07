# Architecture acceptance criteria (research phase only)

No implementation authorization. The following decisions are needed before E1 and subsequent experiment work. Preserve D0.

## Review decision
Confirm that native source artifacts are primary, Lean is mathematical authority, default compilation uses proof-producing source extraction and compositional certified emission, exact-text evidence is required for strict assurance, optional translation validation and WASM are supported, and no separate IR until needed. Record any changed priority. Select no external dependency until theorem/feature/license audit.

## Falsifiable hypotheses
H1 proof-producing shallow extraction yields easier authoring and proof reuse than mandatory deep DSL while preserving actual declaration semantics. Compare with deep-by-construction and direct Lean library baseline.
H2 for canonical output, verified primitive rules + byte checker cost less than independent reifier+symbolic validation for every output, at same target text evidence scope.
H3 structured bitvector Core is cheaper than Wasm as universal witness for scalar modules; Wasm direct backend remains valuable for shared deployment. Compare equal source/target bridges, not stock WASM bytes vs proved Core.
H4 reusable external framework reduces proof and maintenance effort. Evaluate actual theorem boundaries, licenses, runtime dependency and integration cost before writing equivalent infrastructure.
H5 agent-friendly restrictions improve verified task completion and reduce repair effort; compare with ordinary Lean and same specs/tool budget, repeated held-out tasks.

## Required comparison scope
Same pure scalar corpus and independent specification across Lean, C and JS representative targets (native and dynamic). Add Go/Rust/Python/PHP/C++ only after representative semantic rules stable. Wasm compare subset excluding imports/memory/float/loops initially. No arbitrary source acceptance or full language model. Include wrap, branch, acyclic calls, max/min, malicious or accidental output mutations, helper/ABI changes, source/proof identity, invalid host input and equivalent alternative output.

## Measurement / go-no-go
Evidence granularity: exact source, AST, emitted bytes, tool versions, modeled language spec/version, proof replay, allowed axioms, native/host assumptions; distinguish proof from testing. Measure human proof effort, proof/checker size, compile/replay latency, mutation detection, unsupported/unknown outcomes, generated readability, dependency footprint, actual execution performance and per-target incremental cost. Do not invent numerical scores or compare unequal guarantee levels. Use go/no-go gates: actual source correspondence, exact target artifact relation or explicit conditional status, no unauthorized axioms, negative examples rejected, no silent unsupported fallback. If existing framework/direct Lean profile meets same needs at lower cost, simplify. If WASM hub wins on equivalent evidence, reconsider; if canonical emitters cannot be proved economically, promote reification/validator path. No progress percentage based on docs alone.

## Remaining non-research blockers
No actual proof replay or benchmark performed. Strict proof checking versus compiled reflection policy undecided. Source .ps extension workflow, target normative semantics, exact-byte grammar correspondence, cross-prover reuse, library/ABI/effect interfaces and compiler/toolchain licenses remain open. D0 documents are not approval to start E1. Owner review required.
