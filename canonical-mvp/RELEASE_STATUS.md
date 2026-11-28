# Canonical ProofScript v1.0 release scope

The certified release profile covers exact scalar Wasm artifacts checked
against elaborated Lean definitions and pinned external Talos semantics.
The other supplied profiles have the proof and testing coverage listed
below. See [release notes](RELEASE_NOTES_V1.md) for the certified contract.

| Milestone | Implemented and verified scope | Remaining work |
|---|---|---|
| v0.5 typed scalar control | Word arithmetic, Boolean values, equality, unsigned comparison and lazy conditionals. All nine target templates and one deterministic Wasm backend. Lean proofs cover lowering and decoding. [CI](https://github.com/dwijayuda/proofscript/actions/runs/46063416491) | Independent native-language semantics. |
| v0.6 lexical scope | Immutable bindings and acyclic, sequential helpers with two word arguments and inferred result types. Lean proves normalization, frame and call preservation, and scoped text round-trips within the stated bounds. The framed profile assigns function indices and local slots deterministically. [CI](https://github.com/dwijayuda/proofscript/actions/runs/46070786430) | Independent semantics for the framed profile. Native adapters use the proved scalar projection. |
| v0.7 bounded computation | Two immutable scalar cells with explicit fallback or traps, and literal-count loop unrolling up to 16 steps. The framed profile emits a private one-page layout with two little-endian i32 cells, real stores, loads and guard traps. Lean proves indexed selection, iteration refinement, the fixed cell round-trip and the out-of-range root access rule. [CI](https://github.com/dwijayuda/proofscript/actions/runs/46093779436) | Runtime `loop` instructions and arbitrary memory effects are outside this slice. |
| v0.8 extraction | Transparent computable Lean definitions of type `UInt32 → UInt32 → UInt32`, literal words, addition, multiplication and typed lets. Each accepted definition gets a checked equality with the IR word model. The direct Wasm command checks a theorem for the exact emitted bytes before writing them. [CI](https://github.com/dwijayuda/proofscript/actions/runs/46064898863) | Extract typed branches and independently checked helper dependencies. |
| v0.9 attestations | Deterministic SHA-256 binding of actual reference and candidate source and Wasm, a specification bundle, ABI, Lean version and checked proof dependencies. Model, compatible and performance profiles state their claims separately. [CI](https://github.com/dwijayuda/proofscript/actions/runs/46065471768) | The verifier trusts the supplied specification/build pairing and external digest executable. Attestations are unsigned. |
| v1.0 scalar Wasm | Lean proves source round-trips and extraction correctness in their supported domains. Each independently checked Wasm artifact has a kernel theorem for its exact bytes, Talos validation, export resolution, ABI, termination and all-input results. [Artifact evidence](examples/external-proof/lean-scaled.json) | Extend independent Wasm semantics to conditionals, calls, locals and memory. Complete native-language and toolchain correspondence. |

## Feature and target matrix

| Entry point or target | Supported domain | Evidence |
|---|---|---|
| Canonical ProofScript scalar source | Exact single-definition grammar, two UInt32 inputs, word literals, arithmetic, Booleans, comparisons and conditional expressions | Typed parsing, complete text round-trip within the stated source and depth limits, modeled evaluation preservation |
| Scoped ProofScript source | Earlier helper calls, lexical indices, two-cell reads and bounded loops normalized into the same scalar IR | Source-model normalization and framed lowering soundness, complete scoped text round-trip within the documented limits |
| Elaborated Lean input | Safe, transparent, computable word definitions in the accepted arithmetic and let fragment | Kernel equality for each successful extraction, with a bridge to the canonical IR |
| Generated Lean, Rust, Python, JavaScript, TypeScript, 64-bit PHP, C11, Go, 64-bit Lua | Exact scalar templates with word inputs and word or 0/1 Boolean outputs | Checked scalar text round-trip, model-level results, separate runtime tests |
| Canonical Wasm | One `calc(i32,i32)->i32` export, two local reads, word constants, modular arithmetic, comparisons and result-i32 branches | Byte framing and stack validation proofs, deterministic project-local bit-vector semantics, separate engine tests |
| Independently checked scalar Wasm | The arithmetic-only subset of the single-export ABI with no declared locals, imports or effects | Per-artifact Lean theorem over exact bytes using the pinned external Talos validator and operational semantics |
| Framed Wasm | Acyclic two-argument functions, explicit local slots, two guarded memory cells and statically unrolled loops | Frame and scope preservation, binary round-trip under checked bounds, little-endian cell and guard theorems, separate Wasm engine tests |
| Performance profile | Recursively remove syntactic additions by zero and multiplications by one | Lean proof of IR evaluation equality, byte-bound attestations and independent runtime checks |

The Wasm framing theorems assume in-range literals and representable
function-body and code-section sizes. The scalar text theorem requires a
successful type check, at most 128 levels of parser fuel and a source
length at most 16,384 characters. The proof models target accepted
template operations. Native empirical execution assumes the usual
toolchains, unsigned word inputs, and the stated PHP and Lua word sizes.
The axiom ledger identifies ordinary Lean axioms used by each theorem.

## ECMAScript and Zend integer primitives

`Canonical.NativePrimitives` proves composition over all typed scalar
expressions parsed from accepted JavaScript and PHP source. The ECMAScript
model checks binary64 exactness for word addition and follows `Math.imul`,
`ToUint32` and unsigned right shift. The Zend integer model proves that
the signed-representative product fits inside a signed 64-bit long and
that masking preserves its low 32 bits. The reference pins are
[ECMA-262 `7cff4af`](https://github.com/tc39/ecma262/blob/7cff4afe1dd8ee44d877de8dd7e6853f71cf1fd1/spec.html)
and [Zend `aa58018`](https://github.com/php/php-src/blob/aa58018e5a2d69f3c497aa22a085fc897b5c3df8/Zend/zend_operators.c)
(`fast_long_add`, `ZEND_SIGNED_MULTIPLY_LONG`, `bitwise_and_function`).
Both are manually modeled primitive subsets. Runtime conformance of the
generated source remains an open native obligation. The `word-product`
example exercises maximum operands and rejects mutated native sources
that give different results under real runtimes.

## External semantics and toolchains

Talos at commit `33d92eb2ce0c90786dfc58ee9e590e3c74079024` describes
an executable Wasm interpreter and weakest-precondition interface. Its
checked toolchain pin is Lean 4.36.0 and its license is AGPLv3.
LeanExe at commit `4556fa84205eee51b989e365a8519a33655833a2` describes
per-program extraction and proofs in Talos's semantics. Its toolchain
pin is Lean 4.34.1 and its license is Apache-2.0. The compiler stays on
Lean 4.19.0. The independent verifier builds the necessary Talos
modules separately on Lean 4.36.0. The checker translates the exact
arithmetic binary fragment to the Talos AST and proves the validation,
export resolution and execution judgments for each accepted artifact.
[Independent checker](talos-bridge/README.md)
[Talos](https://github.com/cajal-technologies/talos/tree/33d92eb2ce0c90786dfc58ee9e590e3c74079024)
[LeanExe](https://github.com/jsmorph/leanexe/tree/4556fa84205eee51b989e365a8519a33655833a2)

## Reproduction

Run `lake build`, `python3 tests/smoke.py`,
`python3 tests/generate_examples.py --check` and
`python3 tests/inspect_examples.py` from `canonical-mvp/`. The test suite
independently regenerates the committed source, Wasm, proof audit and
attestation artifacts and exercises the real native and Wasm runtimes.
See the [ready-made examples](examples/generated/README.md) and
[proof evidence](examples/generated/PROOFS.md).
The GitHub Actions `talos` job also rebuilds the pinned external modules,
checks `direct.wasm` and regenerates the independent proof evidence.

## Soundness and release claim boundary

Identical Wasm establishes reproducibility. Native certification requires
independent target semantics, representation and environment contracts,
and an explicit runtime conformance assumption or proof. The model,
compatible and performance attestations retain their stated claims.
Nonportable capabilities require their own semantic profile. The architecture
decision gives the requirement IDs and a JavaScript overflow counterexample.
[Wasm witness soundness decision](../docs/WASM_WITNESS_SOUNDNESS.md)
