# Ready-made example outputs

These snapshots are committed so you can inspect them without installing Lean or compiling anything locally. The CI snapshot test regenerates them through the actual Lean CLI, compares every byte and exercises the generated sources and Wasm. See [CI runs](https://github.com/dwijayuda/proofscript/actions?query=branch%3Aresearch%2Fcanonical-lean-wasm-mvp) for evidence. Models are not complete native-runtime proofs.

| Example | Input formula (mod 2³²) | Canonical Wasm size | x=42, y=7 |
|---|---|---:|---:|
| [calc](calc/comparison.json) | 2x + y | 49 | 91 |
| [nested](nested/comparison.json) | (x + y)(x + 2³² − 1) | 52 | 2009 |
| [literal](literal/comparison.json) | 2³² − 1 | 43 | 4294967295 |
| [unsigned-select](unsigned-select/comparison.json) | If x < y, select zero when x = 0 and y − 1 otherwise. Else use 2x. | 83 | 84 |
| [boolean-result](boolean-result/comparison.json) | The 0/1 value of x < y or (x > y and y ≥ 2³¹) | 76 | 0 |
| [scoped-score](scoped-score/comparison.json) | y + max(y, (3x + y) mod 2³²), with nested bindings and helper calls | 73 | 140 |
| [pair-search](pair-search/comparison.json) | Last index of 42 in [x,y], or 2³² − 1 when absent | 167 | 0 |
| [bounded-sum](bounded-sum/comparison.json) | Sum the two cells with zero fallback for two out-of-bounds indices | 225 | 49 |
| [lean-scaled](lean-scaled/comparison.json) | 17x + y extracted from an elaborated Lean definition | 49 | 721 |
| [optimized-calc](optimized-calc/comparison.json) | x + y after eliminating neutral arithmetic | 42 | 49 |
| [packed-sort](packed-sort/comparison.json) | Pack two sorted UInt16 values, with the smaller word in the low 16 bits | 70 | 2752519 |
| [budget-approval](budget-approval/comparison.json) | Return 1 when the requested amount is positive and at most the available budget | 77 | 0 |
| [word-product](word-product/comparison.json) | xy, including the maximum-word inputs that distinguish JavaScript floating multiplication and Zend overflow promotion | 42 | 294 |

Each folder contains Calc.lean, calc.rs, calc.py, calc.mjs, calc.ts, calc.php, calc.c, calc.go, calc.lua, reference.wasm, nine candidate Wasm binaries and comparison.json. Each candidate is byte-identical to the reference in the committed snapshots; CI independently regenerates each file and tests the eight native languages and Wasm. Lean source is elaborated. Native compilers are used only for empirical checks, not canonical bytes.


The conditional, scoped, bounded and extracted snapshots include the exact input `source.ps`. Each
report gives the Wasm hex, input/output cases and exact identity comparisons.
The conditional examples each include 10 boundary cases and 32 seeded random
cases. The ordinary Lean elaborator and evaluator check each conditional
example in addition to the eight native runtimes and the Node Wasm engine.

Reproduce with `lake build` and `python3 tests/generate_examples.py` from
`canonical-mvp/`. Use `--check` to compare committed snapshots and
`python3 tests/inspect_examples.py` to exercise the Lean module decoder
and the separate real-engine trap test.

The extracted example includes its [Lean input and proof command](lean-scaled/Extraction.lean) and the [kernel proof statement and audit](lean-scaled/extraction-proof.txt).

The optimized example includes a 56-byte unoptimized module, the 42-byte optimized module, and an [artifact attestation](optimized-calc/performance-attestation.json) specifying the IR relationship and its assumptions.

The [packed-sort proof](packed-sort/Proof.lean) proves exact packing for UInt16 inputs. The [budget proof](budget-approval/Proof.lean) proves the policy for all natural-number inputs to its generated Lean function.

The scoped score, bounded sum and pair search examples include a separate `framed.wasm` built directly from the scoped source and checked by the real Wasm engine and the Lean framed decoder.

[Checked pair](checked-pair/comparison.json) includes the actual framed Wasm binary, private memory layout, successful word cases and four trapping cases. [Lean scaled](lean-scaled/Extraction.lean) also includes the direct Wasm command and an audit for the theorem about `direct.wasm`.

The v1.0 certified example also has a separate theorem for its exact
`direct.wasm` bytes using the pinned Talos validator and small-step
semantics. [Independent execution proof](../external-proof/lean-scaled.json) · [Release profile](../../RELEASE_NOTES_V1.md)
