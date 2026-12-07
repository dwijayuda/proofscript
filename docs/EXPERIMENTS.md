# Pre-implementation decision gates and experiment plan

> Semantic architecture research refinement: [SEMANTIC-ARCHITECTURE](SEMANTIC-ARCHITECTURE.md), [WASM witness research](WASM-EQUIVALENCE-RESEARCH.md), [equivalence calculus](EQUIVALENCE-CALCULUS.md) and [decision gates](SEMANTIC-RESEARCH-GATES.md) elaborate the candidate proof architecture. The current phase remains documentation-only; no implementation or final selection is authorized.

Status: planning only. No source code, toolchain, CI or package setup should be added until design review authorizes implementation.

## D0 — documentation review (current)
Read the architecture audit and research notes. Decide whether .ps is a Lean source alias or native .lean with export attributes initially; agree on portable-v0 scalar scope, assurance vocabulary and target priority. Resolve conflict between broad transpiler and C-first assurance: broad emitter experiment, narrow proof target. Do not claim current research proves advantages.

## E1 — source workflow
After approval, compare (A) .lean with opt-in marker, (B) .ps staged byte-preserving as .lean, (C) small embedded DSL using Lean elaboration. Pin Lean version by compatibility tests, no new parser. Test two-module imports, names, proof checking, source locations, incremental editor behavior, unsupported syntax and untrusted macros. Acceptance: one reproducible admitted example, correct diagnostic mapping, no alternate semantics introduced. Select least complex approach.

## E2 — semantic kernel of execution (not proof kernel)
Specify scalar types/operations, typed core, pure evaluator, well-formedness, evaluation theorem and source-to-core relation. Corpus: wrap add/sub, comparisons, bool branch, let/call, zero/max, checked errors when admitted. Negative corpus: out-of-range literals, unsupported recursion, hidden extern, wrong type, sorry/axiom, variable scope, overflow preconditions. Acceptance: no placeholder proofs for claimed results; deterministic evaluator and explicit relation to actual source. Reject unsupported constructs.

## E3 — tiny multi-target vertical slice
Emit .lean companion plus C, Rust, JS, Python; add C++ and PHP after same slice passes. Emitters share core, no new language features to satisfy a single target. Provide runnable module and host harness, exact toolchain versions and source maps. Acceptance: each advertised target passes real build/execute with common fixtures and independent oracle; boundary tests include 0, 1, 2^31-1, 2^31, 2^32-2, 2^32-1, invalid inputs and branch behavior. Random and generated well-typed programs; record seeds. Differential success is testing only. If a backend is expensive, defer it rather than silently weaken semantics.

## E4 — first assurance slice
Build proof or independent certificate validation for Lean/core/C scalar operations, exact generated target bytes and exported function contract. Compare a proved emitter to per-artifact bitvector validation. Show a deliberately corrupted emitted program fails. Verify strict axiom and artifact-binding policy. Optional CompCert evaluation with license and supported architecture check. Acceptance: scope-specific theorem and explicit downstream assumptions, no blanket executable claim.

## E5 — practical pilot
Build a reusable pure state-transition or checked quantity library across web (JS/PHP), scripting (Python) and native (C/Rust). Host code manages external systems. Compare against handwritten Lean+FFI / direct Lean extension, Dafny, conventional implementations and existing extraction where fair. Record code size, dependencies, performance, integration steps, correctness evidence, time and target maintenance. Acceptance: useful modules, reproducibility, known unsupported cases; no full app claim.

## E6 — go/no-go
Continue only if project demonstrates value relative to direct Lean use. Compare same tasks, specs and assurance scopes; evaluate AI-agent success with fixed model/budget, repeated trials, held-out tasks, compile/proof repair effort and escaped bugs; report failures and uncertainty. Decide whether to broaden portable core, strengthen one backend, consolidate language into Lean library, or defer weak targets. Revisit self-hosting only after systems profile exists.

## Stage boundaries
D0 is current. E1–E6 are proposed experiments after explicit implementation approval. Existing ROADMAP remains long-term; these experiments refine its early stages, not an implementation completion report. Any new milestone must record hypothesis, competing baseline, data, theorem/assumptions and decision. No automatic move to a wider stage if gates fail.
