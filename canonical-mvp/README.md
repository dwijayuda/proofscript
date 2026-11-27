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

## v0.2: arithmetic semantic models and ready-made examples
See [examples/generated](examples/generated/README.md) for source code, actual Wasm binaries and comparison JSON. Reproduce snapshots with `python3 tests/generate_examples.py`; CI runs `--check` and rejects any byte drift. See [Canonical/Semantics.lean](Canonical/Semantics.lean) for the Python Nat, Rust BitVec and JS word-operation model theorems. These concern explicit abstract models, not a formalization of full native language or runtime semantics. The general text parser/printer round-trip, official Wasm semantics and Lean-term extraction remain open. CI is the authority for proof-checking and executable results.

## v0.3: verified token grammar and independent binary inspection
The real source parser now consumes the typed grammar in [Canonical/Grammar.lean](Canonical/Grammar.lean). Its theorem covers all expressions with valid literals and adequate parser fuel, at the token level; the string lexer and wrapper completeness remain open. [Canonical/Binary.lean](Canonical/Binary.lean) independently decodes the emitted canonical instruction bytes, proves instruction-stream round-trip and combines it with abstract stack preservation. The strict module decoder checks the real module bytes and executes the modeled instructions; complete official Wasm module semantics and binary framing proofs remain open. Inspect a committed example with `lake exe canonical inspect examples/generated/calc/reference.wasm 42 7` (expected 91). See [proof overview](examples/generated/PROOFS.md).

## v0.4: nine source targets, one canonical backend
Adds TypeScript, PHP (64-bit), C11 (uint32_t/uint64_t), Go and Lua 5.4 (64-bit integers). The same restricted expression grammar, re-render check and Wasm backend are used; no additional general-purpose compiler is part of the canonical pipeline. [Canonical/MoreTargets.lean](Canonical/MoreTargets.lean) states word-model correspondence and PHP signed-representative bounds/residue lemmas. PHP converts to signed 32-bit representatives before multiplying to avoid integer-to-float promotion; Lua masks the low 32 bits after 64-bit wrapping. These are scoped arithmetic-model proofs, not verified native runtimes or complete language semantic bridges. See [all generated snapshots](examples/generated/README.md). CI independently executes all eight non-Lean native targets and Wasm; Lean source is elaborated. Example regeneration additionally requires tsc, PHP 8 on a 64-bit build, C11 compiler, Go, and Lua 5.4 with 64-bit integers.
