# Verification architecture and threat model

> Latest D0 recommendation: [ARCHITECTURE-DECISION](ARCHITECTURE-DECISION.md) and [PROOF-PIPELINE](PROOF-PIPELINE.md) refine the earlier candidate: proof-producing source extraction, compositional certified canonical emission plus exact-text checking by default; independent reification and WASM witness optional. See [acceptance criteria](ARCHITECTURE-ACCEPTANCE.md). Earlier alternatives remain research comparisons. No implementation authorized.

> Semantic architecture research refinement: [SEMANTIC-ARCHITECTURE](SEMANTIC-ARCHITECTURE.md), [WASM witness research](WASM-EQUIVALENCE-RESEARCH.md), [equivalence calculus](EQUIVALENCE-CALCULUS.md) and [decision gates](SEMANTIC-RESEARCH-GATES.md) elaborate the candidate proof architecture. The current phase remains documentation-only; no implementation or final selection is authorized.

Status: proposal; no guarantees implemented.

## Separate proof obligations
1. Specification adequacy: human-reviewed requirements and negative cases. A theorem can prove the wrong specification.
2. Source proof: Lean kernel checks stated property on source/model under recorded axioms. Enforce transitive proof policy, including sorryAx, arbitrary axioms, native computation axioms, unsafe/extern/implemented_by and untrusted build extensions where relevant.
3. Source to core: relation between actual admitted elaborated declaration and core, including dependency closure, specialization, proof erasure, and modeled primitive implementations. Do not accept an unrelated generated model merely because it checks.
4. Core transforms: semantic preservation for each pass or checked per-artifact validation.
5. Core to target AST: target-specific value/environment relation, termination, errors, observables, absence of undefined behavior for covered inputs.
6. AST to exact text: independent parser/roundtrip or proved printer/parser relation; bind file bytes to certificate. AST proof alone is not text proof.
7. Target source to execution: compiler/interpreter/runtime/FFI assumptions or independent verified toolchain. CompCert covers specified source and architecture subset, not arbitrary C++/PHP/etc.; review license and toolchain boundary.
8. Deployment: host inputs, resource availability, concurrency, environment, and effects are explicitly scoped. Do not claim whole application correctness from pure module proof.

For total deterministic pure v0, for valid input x, require termination and output relation R(evalCore(P,x), evalTarget(emit(P), encode(x))) under explicit resource and target assumptions. Include rejection behavior at public boundaries if advertised. Merely BehTarget subset BehSource can be vacuous if no target behavior is modeled; require nonempty/defined behavior and relevant termination or trace conditions. For effectful/nondeterministic profiles refine observable traces and separately establish required liveness.

## Three assurance approaches
- Verified compiler: Lean theorem for all accepted programs, transformations and modeled output. Strong but expensive for many targets.
- Translation validation: compiler may be untrusted; independent checker validates exact source/core/target relation for each emitted artifact. For scalar acyclic bitvectors, explore symbolic evaluation and proof-producing equivalence; use a trusted/checked solver certificate or Lean proof, never equate solver success with kernel-checked proof. Handle timeouts and unknown as not validated.
- Differential testing: run reference evaluator and targets on same canonical inputs, fuzz and mutate, compare outcomes. Useful immediately, not universal proof. Exhaustive small finite domains are bounded claims, not full U32 proofs.

Recommended hybrid: one common verified core, verified primitive rules or per-artifact proof certificates, early experimental emitters, first strong target proof in Lean/C, independent validation for others as feasible. Do not present target testing as equivalent to proof. SMT and Alive2 can help within stated scopes; Alive2 is bounded LLVM IR validation, not whole high-level source translation validation.

## Manifest / release policy
Fields: profile version, exact source closure hashes, Lean version/imports, specification and theorem IDs/statements, axiom and trusted extension inventory, canonical core hash, target AST hash and source bytes hash, backend version and flags, runtime helper digests, compiler/interpreter versions, ABI, host assumptions, validation scope/results, resource bounds, exclusions, evidence references. Evidence must bind these exact values. Avoid circular checking by same unchecked translator; independent checker recomputes/validates correspondence rather than trusts manifest assertions.

Use orthogonal labels: source-checked, source-property-proved, lowering-proved, target-source-proved, artifact-validated (with bounds), native-execution-proved, tested, unsupported. A release may contain experimental targets but never label them verified without scoped evidence. Failure of required verification is a hard failure; no silent fallback.

## WASM equivalence
Byte-identical modules can share module semantics with same imports and environment, but different binaries may be equivalent. If both are produced by unchecked compilers, matching bytes do not prove source equivalence. Host calls, traps, resource exhaustion, memory, nondeterminism and runtime versions matter. Use WASM as deployment target and optional validation witness, not a necessary step for PHP/Python/JS or a universal correctness oracle. Translation through C/LLVM is similarly not a proof shortcut.

## Adversarial test plan
Mutate output operation, literal, branch, ABI, proof ID, source digest, dependency, runtime helper and profile; require evidence checker to reject. Include missing/forged proof, injected axiom, stale artifacts, unknown primitives, mis-sized integers, hidden target override, target identifier collisions, unsafe foreign boundary and solver timeout. Avoid running arbitrary untrusted Lean build plugins in an unsandboxed verification service. Evaluate independent checker and compiler-seed provenance separately.
