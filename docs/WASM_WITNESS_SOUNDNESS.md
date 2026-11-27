# Canonical Semantic Compilation with WebAssembly Witnesses

Architecture decision, 2026-11-28. Applies to the research branch; not a claim of v1.0 certification. Companion to [canonical architecture](CANONICAL_LEAN_WASM_ARCHITECTURE.md) and [release status](../canonical-mvp/RELEASE_STATUS.md).

## Decision

Lean is the mathematical authority. The canonical executable IR (CEIR) is the operational semantic reference for its declared profile. Wasm is a portable executable witness, not the source of truth for native-language execution. Keep the shared deterministic Wasm backend and independent reconstruction of actual emitted source. Strengthen the semantic bridges; do not replace them with byte comparisons. Use the native-language compiler/interpreter normally for production source output, or deploy the actual canonical Wasm module through checked bindings.

## Two paths, two claims

```text
   Lean specification + computational definition / checked .ps elaboration
                                |
                       extraction/refinement proof
                                v
                       canonical executable IR p
                        /                    \
             target source G_T(p)       canonical Wasm W(p)
                    |                         |
         independent parsing R_T              |
                    |                         |
            reconstructed IR q                |
                    |                         |
              canonical W(q) ------ bytes -- W(p)

   target source G_T(p)              canonical Wasm W(p)
             |                                |
   actual PHP / JS / C / ...          actual Wasm engine
             |                                |
      target observations               Wasm observations
             +----- related only by checked semantic bridges,
                    ABI/environment contracts and runtime assumptions
```

The upper comparison is a structural and reproducibility check. The lower comparison is a semantic claim. A custom PHP-to-Wasm adapter does not execute Zend Engine; a JS-to-Wasm adapter does not execute ECMAScript. Identical W(q) and W(p) alone establish identity of the Wasm bytes, not correctness of the source, parser, compiler, or host.

## Formal obligations

Let E(p,x,h) denote CEIR execution for valid input x and modeled environment h; G_T emits a target program, R_T reads actual source and reconstructs CEIR, W emits deterministic Wasm bytes, and S_T and S_W denote separately specified target and Wasm semantics. Use a representation relation and an observation relation rather than literal equality when types, state or effects differ.

| ID | Obligation | Claim |
|---|---|---|
| EX | Lean computational meaning / checked .ps meaning refines E(extract(def),x,h) | Source extraction and proof erasure preserve intended computation |
| RT | R_T(G_T(p)) = some p within declared size/type/grammar limits | Supported source round-trip |
| SB | R_T(s) = some q implies s is bound to the accepted target syntax | Actual bytes, not an IR sidecar |
| TS | R_T(s) = some q and Valid_T(x,h) imply S_T(s,encode_T(x),h_T) relates to E(q,x,h) | Independent target subset semantics, including representations and observable effects |
| WS | W(p) validates and S_W(W(p),encode_W(x),h_W) relates to E(p,x,h) | Module encoding, validation, ABI and execution preservation in independently identified Wasm semantics |
| NR | Native execution conforms to S_T; Wasm runtime conforms to S_W; bindings satisfy their contracts | Explicit trusted assumptions unless proved separately |
| AB | Evidence binds actual source, IR, compiler/specification version, profile, ABI, proof dependencies, target artifacts and assumptions | No substitution or stale evidence |
| OP | E(opt(p),x,h) relates to E(p,x,h) under checked optimization preconditions | Different optimized IR/bytes may be equivalent |

For pure deterministic total functions, if both independently specified semantics preserve E and representations are compatible, transitivity yields equality of decoded results. For stateful or nondeterministic programs, specify trace/refinement relations, termination/divergence, traps/errors, state and external effects; do not silently strengthen refinement into full observational equivalence. Properties of the application itself require a separate specification and proof. A correct compiler can faithfully compile incorrect application logic.

Exact IR equality is the primary structural check. W(q)=W(p) follows from q=p for deterministic W; the reverse is not generally valid (W may be noninjective). Byte equality is sufficient for identical module bytes under the same semantics and environment, not necessary for semantic equivalence. A structural mismatch is not a counterexample to semantic equivalence. Reject unsupported constructs or return unknown; do not silently accept them.

## Counterexample: unsound source adapter

For UInt32 multiplication, the canonical meaning is (a*b) mod 2^32.

```js
// Incorrect for all UInt32 inputs: Number multiplication can round.
function bad(a,b) { return (a*b) >>> 0; }
// Correct word operation under the declared ECMAScript domain.
function good(a,b) { return Math.imul(a,b) >>> 0; }
```

For a=b=4294967295 the mathematical low word is 1; bad returns 0, good returns 1. A wrong custom adapter could map both to i32.mul and produce identical Wasm. That is a false native equivalence claim. The current exact-template adapter uses Math.imul and rejects modified templates. That mitigates this example, but does not eliminate the obligation to prove the template semantics against the independent target specification.

## Target contracts and proof reuse

| Target | Required domain and semantic bridge |
|---|---|
| JS/TS | Exact integer Number inputs in [0,2^32-1]; ordinary unmodified built-ins, Math.imul/ToUint32, correct coercion, TS erasure; prove numeric range and control flow |
| PHP | 64-bit signed integers; valid word inputs, signed32 representatives before multiplying, signed product range and low-word mask; no float promotion; correct strict-type calls |
| Python | Built-in int, not arbitrary overloaded objects; modulo semantics and branch evaluation; resources and interpreter assumptions explicit |
| C | C11 fixed-width uint32_t/uint64_t available; unsigned conversions, promotions, evaluation order and absence of undefined behavior for generated fragment |
| Rust / Go | Fixed-width word types and wrapping operations; representation and runtime/compiler assumptions |
| Lua | Lua 5.4 with 64-bit integers; wrapping arithmetic and low-bit masking |
| Lean | Elaborated safe computational definitions and checked extraction; proof erasure and executable implementation assumptions |
| Wasm | Spec/version/feature set, validation, instruction/section encoding, ABI and host imports; runtime conformance |

For PHP, signed representatives lie in [-2^31,2^31-1], so the product fits signed 64-bit. Masking the low 32 bits preserves the modular result. For JS, addition of two words is below 2^33 and exact in binary64; multiplication uses Math.imul, not ordinary Number multiplication. Existing model lemmas are not by themselves mechanizations of ECMAScript or PHP. Prove the semantics of actual accepted helpers, then compositional correctness over the typed AST. Reuse the shared word model only after establishing each language-specific primitive bridge; avoid defining target meaning as E(R_T(s)).

A shared reference requires one semantic bridge per target/profile, rather than a separate pairwise equivalence construction for every language pair. This reduces relationship count, not necessarily proof cost; compiler changes and new constructs require compositional proof maintenance.

## Deployment and capabilities

- Native source: generated PHP runs in Zend Engine, JavaScript in an ECMAScript engine, C/Rust through native toolchains. Certification is conditional on conformance to the modeled subset and environment.
- Canonical runtime: distribute one actual Wasm module and host bindings; eliminate native source compiler bridges for the core calculation, not Wasm engine, ABI or host-contract obligations.
- Systems/native profiles: do not require every program or hardware operation to have a portable Wasm witness. Use Lean-defined semantics and profile-specific refinements for memory, atomics, interrupts and FFI. Unsupported target/profile pairs fail closed.
- External effects: model database, filesystem, network, time, randomness and host calls with explicit contracts, errors, state changes and traces. A module proof does not prove WordPress hooks, database transaction behavior, operating-system scheduling or hardware correctness. A simulator is not the physical environment.

## Evidence policy

Keep the current attestation profiles (model, compatible, performance) and their actual claims; they do not certify a native runtime. Record distinct evidence for source extraction, round-trip, accepted source identity, target model correspondence, independent target-spec bridge, Wasm model correspondence, independent Wasm-spec bridge, byte identity, native runtime tests, host assumptions, and artifact binding. Label absent obligations open/unsupported. Runtime tests are empirical, never proof. Do not advertise any certified profile without its corresponding checked theorem chain and declared trust boundary.

## Implementation and release priorities

1. Preserve existing canonical pipeline and reproducible examples; strengthen JS and PHP helper-level bridges first, including maximum-word multiplication, type/coercion and overflow counterexamples; use pinned independent specifications.
2. Extend primitive bridge proofs compositionally to typed control flow, scoped functions and future memory/effects. General parser/printer proofs and actual text binding remain distinct.
3. Connect project-local Wasm execution relation and exact emitted bytes to an independently mechanized Wasm standard fragment, including frame, validation and ABI obligations; audit versions and licenses before reuse.
4. Extend certificates with granular obligations and explicit assumptions; verify against actual bytes and trusted build/specification identity. Test mutated code and manifests, actual native toolchains and a real Wasm engine independently.
5. Support native source and actual Wasm deployments; measure runtime, code size, proof latency and integration burden separately. Use profile-specific semantics for nonportable systems code.
6. Do not release a certified v1.0 on the basis of byte equality or model-only proofs. Narrow release scope or retain prerelease if required bridges remain open.

## Baseline at this decision

The checked-out research branch has advanced beyond v0.4: [release status](../canonical-mvp/RELEASE_STATUS.md) records scoped v0.5–v0.9 development, scalar and scoped text round-trips, elaborated Lean extraction for a restricted word fragment, byte framing/stack and framed-call proofs, local Wasm semantics and unsigned artifact attestations. Last verified implementation before this documentation decision: [2cf6cef](https://github.com/dwijayuda/proofscript/commit/2cf6cefb9c8b059d5168dba019a04ae32240ad18), [passing CI](https://github.com/dwijayuda/proofscript/actions/runs/46070786430). Independent native-language bridges, independent Wasm standard correspondence, memory and other stated release obligations remain open. This document adds no new theorem or execution evidence.

## Normative references for future bridge work

- ECMAScript specification: https://tc39.es/ecma262/ (Math.imul, Number operations, ToUint32).
- PHP manual: https://www.php.net/manual/en/language.types.integer.php and https://www.php.net/manual/en/language.operators.bitwise.php.
- WebAssembly core specification: https://webassembly.github.io/spec/core/.
- See the canonical architecture and release status for candidate mechanizations. These references are proposed proof inputs, not a claim that their semantics have already been mechanized here.
