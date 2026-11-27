# Ready-made example outputs

These snapshots are committed so you can inspect them without installing Lean or compiling anything locally. The CI snapshot test regenerates them through the actual Lean CLI, compares every byte and exercises the generated Rust/Python/JS and Wasm. See [CI runs](https://github.com/dwijayuda/proofscript/actions?query=branch%3Aresearch%2Fcanonical-lean-wasm-mvp) for evidence. Models are not complete native-runtime proofs.

| Example | Input formula (mod 2³²) | Canonical Wasm size | x=42, y=7 |
|---|---|---:|---:|
| [calc](calc/comparison.json) | 2x + y | 49 | 91 |
| [nested](nested/comparison.json) | (x + y)(x + 2³² − 1) | 52 | 2009 |
| [literal](literal/comparison.json) | 2³² − 1 | 43 | 4294967295 |

Each folder contains Calc.lean, calc.rs, calc.py, calc.mjs, calc.ts, calc.php, calc.c, calc.go, calc.lua, reference.wasm, nine candidate Wasm binaries and comparison.json. Each candidate is byte-identical to the reference in the committed snapshots; CI independently regenerates each file and tests the eight native languages and Wasm. Lean source is elaborated. Native compilers are used only for empirical checks, not canonical bytes.
