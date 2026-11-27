# Canonical ProofScript MVP (experimental)
See [architecture](../docs/CANONICAL_LEAN_WASM_ARCHITECTURE.md).

A dependency-light Lean 4/Lake proof of concept, deliberately isolated from legacy PSC.
P0 arithmetic slice only: two UInt32 inputs x,y, literals, addition and multiplication modulo 2^32. Input text must be canonical and newline-terminated. No general .ps compatibility or arbitrary Lean extraction. The generated Lean source is an executable Nat-modulo model; the source theorem in Canonical.lean refers to the explicit IR. Generated Rust, Python and JS require inputs in [0,2^32-1], normal language runtime and unmodified helpers (including JS Math.imul). Wasm uses i32 bit patterns; callers decode result unsigned. The generated Lean function agrees with that domain only; its raw x/y arguments are not normalized at entry.

```sh
cd canonical-mvp
lake build
lake exe canonical build examples/calc.ps out
lake exe canonical verify python out/calc.py examples/calc.ps out/python.wasm
cmp out/reference.wasm out/python.wasm
python3 tests/smoke.py
```

Requirements: pinned Lean via elan, Python 3, Node and rustc for tests. No external compiler is used to reconstruct canonical Wasm; rustc and runtime tools only provide independent empirical checks.

## Evidence ledger
- Implemented: IR evaluator, abstract stack compiler, restricted source parser/printer, canonical wrapper checking, Wasm byte writer and CLI.
- Theorem source: abstract stack compilation correctness, closed execution corollary, conditional canonical binary identity. These theorem declarations must pass Lean CI before reporting them as checked. No sorry intended.
- Test source: reconstruction/byte equality for four outputs, negative mutation tests, runtime checks and high-bit literal test.
- OPEN: general parser/printer round-trip theorem; formal target-language semantics and bridges; Lean-term extraction; formal Wasm decoder/encoder and official operational-semantics correspondence; certificate provenance; actual runtime/compiler correctness.
- Claim ceiling: experimental source and test implementation, NOT certified transpilation. Local Lean build was unavailable during initial authoring. See CI for actual execution evidence.
