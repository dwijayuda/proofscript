# Related work: focused research and implications

Reviewed 2026-12-08 using public documentation and research abstracts. This is a focused desk review, not an exhaustive systematic survey, implementation audit or reproduced benchmark. Version-specific claims must be checked when selecting dependencies.

## Verification-oriented extraction
- Dafny reference: https://dafny.org/latest/DafnyRef/DafnyRef and https://dafny.org/dafny/Installation . Dafny translates verified source to multiple target languages, with varying backend maturity and runtime requirements. This is the closest product precedent, so multi-target verification-aware transpilation alone is not novel. Its translation documentation distinguishes verification, source generation and host compilation.
- Verified VCG and Verified Compiler for Dafny: https://research.chalmers.se/en/publication/550353 . A research verified path to CakeML demonstrates source proof preservation through a compiler; it is not evidence all production Dafny backends are verified.
- KaRaMeL/Low*: https://github.com/FStarLang/karamel and https://fstarlang.github.io/lowstar/html/Setup.html . Low-level restricted F* extraction to readable C, with explicit memory model and integration with host code. The KaRaMeL README describes paper-level formalization relating Low* to Clight; do not infer a mechanically verified implementation from that statement.
- Aeneas/Eurydice: https://aeneasverif.github.io/projects/ . Rust to functional verification models (including Lean), and Rust-to-C interoperability. Alternative when existing Rust is the primary source. ProofScript can explore reusable target semantic models, not assume they certify reverse codegen.
- Why3: https://why3.org/doc/manpages.html and https://why3.org/ . WhyML extraction and verification conditions. Isabelle code generation: https://isabelle.in.tum.de/website-Isabelle2026-RC0/dist/library/Doc/Codegen/Introduction.html . Equational definitions as a basis for extraction to functional targets. Both motivate separating logic and executable fragments.

## Reuse and multi-target engineering
- Lean: https://lean-lang.org/doc/reference/latest/Elaboration-and-Compilation/ and https://lean-lang.org/doc/reference/latest/Notations-and-Macros/Elaborators/ . Reuse syntax and elaboration infrastructure. Lean's normal compiler produces C; this does not mean portable standalone C or mechanically verified code generation. https://lean-lang.org/faq/ distinguishes theorem-checking TCB from executing compiled code.
- Haxe: https://haxe.org/documentation/introduction/compiler-targets.html and https://haxe.org/manual/target-syntax.html . Demonstrates source targets including PHP/Python/JS/C++; target-specific capabilities differ and raw target syntax escapes bypass validation. Use explicit capability profiles, avoid unverified escapes.
- Nim: https://nim-lang.org/docs/backends.html . C/C++ and JavaScript backend families; platform-specific features differ. Useful baseline for source integration and runtime choices, not a verified compiler precedent.
- MLIR: https://mlir.llvm.org/docs/DialectConversion/ and LLVM https://llvm.org/docs/LangRef.html . Dialect legalization is useful architecture inspiration; LLVM poison/UB and low-level representation complicate high-level semantics. Do not require MLIR/LLVM for tiny portable core.
- CompCert: https://compcert.org/doc/ and https://compcert.org/man/manual001.html . Mechanized semantics preservation for supported C and targets. Check actual theorem boundary, assembly/linking, licensing (https://compcert.org/download.html), and model correspondence before use.
- Translation validation: Zaks and Pnueli, https://llvm.org/pubs/2008-11-PASTE-CompilerValidation.html ; Alive2 (PLDI 2021), https://doi.org/10.1145/3453483.3454030 and https://github.com/AliveToolkit/alive2 . Per-translation checks are promising; bounded LLVM validation is not universal proof of C/JS/PHP equivalence.

## Platform semantics references
- ECMAScript: https://262.ecma-international.org/ (Number and bitwise operations).
- Rust: https://doc.rust-lang.org/stable/std/primitive.u32.html (explicit checked/wrapping operations).
- PHP: https://www.php.net/manual/en/language.types.integer.php (platform integer range and overflow).
- WASM: https://www.w3.org/TR/wasm-core/ (host imports and core execution boundaries).
Exact version pinning and full independent semantics models are open work.

## Differentiation hypotheses
The project could combine Lean-native proof reuse, deliberately small portable semantics, readable native source outputs, independent per-target evidence and agent-oriented diagnostics. Existing projects cover many individual and combined aspects. Novelty is unestablished; run practical and assurance-matched comparisons. Negative outcome (ordinary Lean extension is sufficient) is acceptable. Do not create independent grammar or kernel solely to distinguish branding.
