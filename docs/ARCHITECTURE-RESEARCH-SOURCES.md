# Architecture literature and reuse candidates

Focused desk research dated 2026-12-08 using primary documentation, abstracts and project design descriptions. No local builds, proof replay, full paper audit or reproduced performance measurements. Sources may evolve; pin commits and inspect actual proof statements before choosing dependencies.

| Source | Relevant result | Limit / decision |
|---|---|---|
| Lean reference and FAQ | Elaborated terms checked by kernel; execution extends TCB | A Lean theorem is not compiled execution correctness |
| CertiCoq-Wasm, CPP 2025 | Verified ANF-to-Wasm backend against WasmCert-Coq | Not proof of Lean extraction, native C/Rust/PHP, or host bindings |
| WasmCert 1.0, Watt et al. | Mechanized Isabelle/Rocq Wasm semantics and verified interpreter work | Match actual version and supported features; cross-prover bridge |
| CompCert | Semantic preservation for supported defined C and assembly | Need exact C source/Clight relation, linker/host assumptions and license review |
| CakeML | Multiple semantics-preserving IRs and verified runtime/bootstrap | Different source language and proof assistant |
| Trust-Lean | Shared Core IR and Lean-checked frontend/codegen research | Design spec marks actual C/Rust emitter semantic proof as stretch goal; verify current status before adoption |
| VeIR/Lean-MLIR, ITP 2024 | Generic SSA semantics and verified rewrite framework | Not complete Lean-to-all-languages compiler; useful when structured IR no longer enough |
| Peregrine | Cross-proof-assistant extraction pipeline, partially verified Lean frontend | Inspect source fragment, proof bridges and Rocq TCB |
| Alive2, PLDI 2021 | Bounded LLVM translation validation | Not source-to-source or unbounded universal proof |
| LeanSAT, OOPSLA 2025 | Verified bitblasting and LRAT-based verification | Compiled reflection TCB; pinned version and strict replay experiments |
| K Framework/KJS | Executable language semantics and symbolic analysis | Version coverage, independent semantics and cross-framework proof bridge need review |
| WIT/Canonical ABI | Cross-language Wasm interface and representation conventions | ABI interoperability alone is not semantic or host correctness |

## Primary links
- https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/
- https://lean-lang.org/faq/
- https://doi.org/10.1145/3703595.3705879
- https://www.doc.ic.ac.uk/~pg/publications/Watt2021Two.html
- https://compcert.org/man/manual001.html
- https://www.cambridge.org/core/journals/journal-of-functional-programming/article/verified-cakeml-compiler-backend/E43ED3EA740D2DF970067F4E2BB9EF7D
- https://github.com/lambdaclass/trust-lean/blob/main/DESIGN_SPEC.md
- https://grosser.science/lean-mlir/
- https://doi.org/10.4230/LIPIcs.ITP.2024.9
- https://peregrine-project.github.io/
- https://doi.org/10.1145/3453483.3454030
- https://doi.org/10.1145/3763167
- https://leanprover.github.io/hex/docs/Lean/Elab/Tactic/BVDecide.html
- https://kframework.org/
- https://github.com/kframework/javascript-semantics
- https://component-model.bytecodealliance.org/advanced/canonical-abi.html
- https://doi.org/10.1145/3460860 (trace-relating correctness and secure compilation)
- Target normative references: https://go.dev/ref/spec , https://262.ecma-international.org/ , https://doc.rust-lang.org/reference/ , https://www.php.net/manual/en/language.types.integer.php , https://docs.python.org/3/reference/ . C/C++: select versioned standards or formal subsets and document relation.

## Research priorities before dependency adoption
Audit Trust-Lean and VeIR actual theorem signatures and target scope, existing Lean extraction facilities and Wasm semantics in theorem provers. Compare reuse vs small standalone Lean library. Review licenses and proof assistant interoperability; no theorem transfer by copying claims across logics. Look for target-subset semantics/parser existing artifacts, especially CompCert Clight, Rust and JS, Go/PHP/Python gaps. Assess whether formal subset model vs restricted proof-producing interpreter saves effort. No claim of novel combination without systematic prior-art review.
