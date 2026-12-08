# Portable Core v0 candidate

> Latest D0 recommendation: [ARCHITECTURE-DECISION](ARCHITECTURE-DECISION.md) and [PROOF-PIPELINE](PROOF-PIPELINE.md) refine the earlier candidate: proof-producing source extraction, compositional certified canonical emission plus exact-text checking by default; independent reification and WASM witness optional. See [acceptance criteria](ARCHITECTURE-ACCEPTANCE.md). Earlier alternatives remain research comparisons. No implementation authorized.

> Semantic architecture research refinement: [SEMANTIC-ARCHITECTURE](SEMANTIC-ARCHITECTURE.md), [WASM witness research](WASM-EQUIVALENCE-RESEARCH.md), [equivalence calculus](EQUIVALENCE-CALCULUS.md) and [decision gates](SEMANTIC-RESEARCH-GATES.md) elaborate the candidate proof architecture. The current phase remains documentation-only; no implementation or final selection is authorized.

Status: original candidate retained for history. T4 now implements a narrower [portable scalar Core](../ProofScript/Theory/Core.lean), documented in [T4 research](T4-RESEARCH.md) and [verification](T4-VERIFICATION.md). No target grammar or production extraction. The earlier feature table is a roadmap, not a claim all features are implemented.

## Scope
Use mathematical definitions in Lean for reasoning and a restricted executable calculus for target-independent behavior. Prefer typed deep embedding, with explicit, checkable source quotation or elaboration relation. A semantic function is not the same as a host-language runtime. Evaluate shallow embedding (ordinary Lean defs plus checked reification) vs deep embedding (typed constructors plus generated definitions). Avoid independent kernel; no raw Lean Expr treated as execution semantics without relation.

| Feature | v0 candidate | Later / excluded |
|---|---|---|
| Types | Bool, U32, Unit; scalar products as next increment | strings, floats, unbounded integers, recursive ADTs, pointers |
| Expressions | literals, variables, typed let, if, equality, unsigned comparison, add/sub wrap, explicit checked add; calls in acyclic graph | arbitrary higher-order, mutation, general recursion, typeclass dispatch at runtime |
| Multiplication | defer or implement with target-specific exactness proof | raw JS Number/PHP int multiply for full U32 range |
| Division/shifts | defer until explicit zero and shift-count policy | target default behavior |
| Errors | tagged result (after scalars) or explicit precondition with checked wrapper | unchecked exceptions / panic |
| Effects | pure, deterministic, total under model | IO, allocation, FFI, concurrency |
| Data layout | abstract products, explicit serialization later | assume identical ABI across languages |
| Proofs | full Lean for specs; erase only proof-only data with correctness relation | admit arbitrary axioms or native trust silently |

U32 value space = integers 0 through 2^32-1. Add/sub modulo 2^32; checked operations distinguish failure from wrap. Bool is not an integer; no coercive truthiness. Evaluation order left-to-right; if evaluates only selected branch. Function names resolved before core admission. Immutable values and no implicit observable mutation. Acyclic call graph and finite expression structure permit total evaluation; require resource bounds for target termination guarantees. Distinguish proof-only dependent types and executable data that carries a proof from erased evidence. Keep data needed for execution. Define syntactic well-formedness, value relation, interpreter, evaluation judgment and typed module environment with versioned primitive table.

## Illustrative source sketch
The following uses existing Lean-like syntax but export marker and core admission policy are proposed:
    def nextCount (n : UInt32) : UInt32 := n + 1
    -- Proposed export declaration identifies nextCount and its exact semantics.
    -- A theorem can express modular arithmetic; ordinary arithmetic n+1
    -- is not a valid no-overflow claim for every U32.

Better initial theorem: result equals (n+1) modulo 2^32. For a no-wrap contract require n < max or return a checked error. Lean UInt32 implementation overrides may need explicit model and checked correspondence; do not assume the compiled Lean primitive is proved by kernel reduction.

## IR design
Start structured, typed, first-order A-normal expressions; explicit argument evaluation and let ordering, no optimizer required. Use named source symbols with stable IDs, internally scoped indices or unique IDs; validate variable binding, call signatures and acyclic dependencies. Keep semantic IR independent of source spans and provenance metadata; hash canonical encoding/version, not arbitrary pretty-printed text. Prefer total normalization passes with proved preservation. Later CFG/SSA for loops and low-level features only when justified. Target ASTs are distinct from semantic IR; printers must escape identifiers/literals and preserve precedence.

## Profiles
portable-v0 = common scalar semantics across certified supported targets. portable-data = tagged products/records/fixed arrays after approval. managed-app = explicit allocation and host effects; systems = memory/ABI/atomics/MMIO; each is separately versioned and may target a subset. A module declares required capabilities and dependencies. A target cannot silently degrade a profile or erase obligations. Cross-profile calls require modeled adapters.
