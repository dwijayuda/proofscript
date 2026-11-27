# Canonical ProofScript release status

The research branch remains a prerelease. The v0.5 implementation adds
typed conditionals and a structured instruction decoder. See the
[proof evidence](examples/generated/PROOFS.md) and
[ready-made artifacts](examples/generated/README.md).

| Gate | Evidence or remaining obligation |
|---|---|
| v0.5 typed expressions and structured branches | Implemented for the two-word scalar ABI and all nine restricted adapters. Lean checks typing consequences, continuation-preserving lowering and instruction decoding. Native and Wasm engines exercise concrete examples separately. [GitHub Actions passed for commit 404f4dd](https://github.com/dwijayuda/proofscript/actions/runs/46063416491). |
| v0.6 immutable locals and functions | Lexical bindings and an acyclic, typed helper graph are implemented and proved for pure normalization. Separate Wasm function indices, local slots and native helper preservation are open. [GitHub Actions passed for commit 4a8be32](https://github.com/dwijayuda/proofscript/actions/runs/46064103700). |
| v0.7 bounded arrays and loops | Two immutable scalar cells and statically bounded unrolling have checked source-model preservation. Linear memory, trapping accesses and non-unrolled loops remain open. [GitHub Actions passed for commit 0f8ce42](https://github.com/dwijayuda/proofscript/actions/runs/46064469920). |
| v0.8 Lean extraction | Kernel-elaborated UInt32 arithmetic and lets have per-definition kernel-checked equality, a general IR semantic bridge and explicit dependency checks. Extraction of branches, helper calls and wider Lean fragments remains open. |
| v0.9 artifact certificates | Deterministic SHA-256 attestations bind source, compiler specification, Lean version, ABI, proof dependencies and both actual Wasm files. Separate compatible and performance profiles carry explicit assurance and deviations. Signature and independent proof of the external hashing tool are outside scope. |
| v1.0 scoped certification | Requires complete text round-trips, independent source semantic binding, extraction correctness and execution preservation through full module framing against an identified mechanized Wasm semantics. |

The assumptions for empirical execution are well-formed source inputs,
unsigned 32-bit argument values, the pinned Lean toolchain, ordinary
native toolchains, and 64-bit PHP and Lua integer implementations.
The Lean and Wasm runtime checks use their normal execution mechanisms.
The models make no guarantee about native compiler or engine correctness.
