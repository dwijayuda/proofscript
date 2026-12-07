# Transpiler-first product and architecture proposal

> Latest D0 recommendation: [ARCHITECTURE-DECISION](ARCHITECTURE-DECISION.md) and [PROOF-PIPELINE](PROOF-PIPELINE.md) refine the earlier candidate: proof-producing source extraction, compositional certified canonical emission plus exact-text checking by default; independent reification and WASM witness optional. See [acceptance criteria](ARCHITECTURE-ACCEPTANCE.md). Earlier alternatives remain research comparisons. No implementation authorized.

> Semantic architecture research refinement: [SEMANTIC-ARCHITECTURE](SEMANTIC-ARCHITECTURE.md), [WASM witness research](WASM-EQUIVALENCE-RESEARCH.md), [equivalence calculus](EQUIVALENCE-CALCULUS.md) and [decision gates](SEMANTIC-RESEARCH-GATES.md) elaborate the candidate proof architecture. The current phase remains documentation-only; no implementation or final selection is authorized.

Status: recommended for review, not implemented. Preserve Option B and avoid a separate parser.

## Product
One canonical .ps program, containing executable declarations, contracts and Lean proofs, produces ordinary source files: .lean, .rs, .c/.h, .cpp/.hpp, .js (and eventually .ts), .php, .py, later other languages. Output is a library or module before a standalone application. Consumers use normal Cargo, CMake/cc, Node, PHP or Python tools. Generated files are not the source of truth; edits belong in source or a host adapter. No promise of arbitrary source-to-source conversion, all targets supporting all features, or entire existing applications automatically verified.

## .ps and Lean
Candidate A: ordinary Lean-compatible source text with an opt-in execution attribute/command and a .ps extension. A small CLI stages files as .lean modules or calls Lean's frontend through supported APIs; preserve original path, module identity, import graph and diagnostic ranges. No regex translation or second parser. Verify how module discovery, imports, Lake and LSP behave in a controlled experiment.
Candidate B: native .lean files importing ProofScript with explicit export markers; simplest initial workflow. .ps is a later alias once behavior is demonstrated.
Candidate C: embedded syntax with a small typed AST and elaborator; only where ordinary definitions cannot encode explicit semantics. Prefer standard Lean syntax and canonical APIs.

The .lean output is different from a runtime backend: it may be a human-readable proof companion (source definitions/specs/proofs with required imports), a normalized core certificate module, or an executable Lean model. Name these artifacts explicitly. A generated .lean file checking in Lean alone does not certify that C/Python/etc. match it. Never regenerate unproven specs or weaken obligations. Keep stable theorem identifiers and exact source/core bindings. If source uses a custom elaborator, the emitted Lean may still require the ProofScript package; standalone Lean output is a separate portability goal.

## Compilation pipeline
    .ps (Lean-compatible text) / .lean
      -> Lean parse + elaborate + kernel-check specifications
      -> executable admission / dependency closure / checked quotation
      -> typed portable core + reference semantics
      -> shared verified or validated normalization
      -> per-target legalization + typed target AST
      -> deterministic printer + source map
      -> target source, host API, evidence manifest
      -> optional conventional compiler/interpreter / artifact validation

The proof branch emits .lean proof companion, canonical core model and theorem witnesses. Proofs remain Lean, not Python comments. Artifacts contain target-specific evidence rather than one global green flag.

## Module boundaries (proposed)
- Frontend: Lean adapter, source mapping, exports, import and trust policy.
- Core: types, typed IR, evaluator, formal semantics and theorem statements.
- Lowering: checked conversion, specialization, normalization and legality.
- Backends: target-specific AST, semantics, legalization, printer, ABI and minimal support code.
- Evidence: manifest, checker interface, source/IR/artifact digest binding and proof policy.
- CLI: check, emit, build, verify, inspect, explain; no bespoke package manager.
- Conformance: generated examples, differential and adversarial testing, independently parsed outputs.

## CLI sketches (not current commands)
    psc check Counter.ps --profile portable-v0
    psc emit Counter.ps --target lean,c,rust,js,python --out dist/
    psc emit Counter.ps --target cpp,php --out dist/
    psc build Counter.ps --target c
    psc verify dist/manifest.json --require target-source-proof
    psc explain Counter.ps --target php

Use explicit versioned profiles and capabilities. check verifies selected source properties and admission; emit creates source artifacts; build invokes optional host tools; verify checks evidence rather than merely rerunning tests. Unsupported constructs return stable diagnostics and no partial assured artifact. File layout example: dist/lean/Counter.lean, dist/c/counter.c and counter.h, dist/rust/counter.rs, dist/js/counter.mjs, dist/python/counter.py, dist/cpp/counter.cpp, dist/php/Counter.php, dist/manifest.json. Deterministic exports, namespaces, sanitized identifiers, stable mangling and reserved-word handling required. Never silently invoke arbitrary host build scripts.

## First useful product
Portable library for checked quantity/price arithmetic, authorization/state transitions and binary encoding. Use synthetic data and pure operations. Put DB/network/UI in host code; assumptions about host inputs, authorization and persistence are explicit. Host-side wrappers must validate values and enforce preconditions not expressible in target types. This is a path to existing web, native and embedded projects, not a claim of verified full-stack deployment.

## Direction after pilot
Broaden data types, modules and effects based on concrete use cases. Offer native source output for ordinary interop and an optional WASM package for sandboxed deployment. Retain C as a primary systems path and later consider self-hosting. No mandatory reliance on WASM equivalence or LLVM.
