# Pre-implementation architecture review

Date: 2026-12-08. Status: research recommendations; no implementation authorized by this document. Option B remains adopted; transpiler-first is the recommended experiment, not a proven outcome.

## Review of the existing design
| Document | Strength | Gap / proposed correction |
|---|---|---|
| OPTION-B | Reuses Lean rather than recreating a kernel; separates proof and execution | .ps source workflow unspecified; distinguish Lean-compatible syntax, Lean elaboration and executable admission. C-first should mean first systems assurance target, not sole initial product target. |
| CORE-AND-VERIFICATION | Small typed core, explicit trust boundary | Product/sum types need logical vs ABI layout distinction; source elaboration correspondence and printed-text fidelity need concrete validation; proof erasure and native-decision trust require dependency policy. |
| ROADMAP | Milestone gates and restrained scope | A narrow multi-target pilot can test portability earlier; stage zero should be documentation only and toolchain/implementation should await review. |
| BOOTSTRAPPING | Self-hosting is optional, not a proof | Separate seed compiler, frontend, linker, runtime and proof checker. Do not promise full C/Lean support or universal portability. |
| RESEARCH | Good starting references | Add nearest competitors, empirical evaluation, semantic pitfalls, alternative architectures and explicit unresolved questions. |
| LEGACY-MIGRATION | Exact Git archive, preserved evidence | No old assurance transfers automatically. Keep immutable. |

## Defensible identity
A proof-friendly transpiler which generates ordinary source modules for existing ecosystems is useful sooner than a new native language ecosystem. Lean supplies proof checking; ProofScript supplies executable admission, explicit portable semantics, an auditable compilation pipeline and per-artifact evidence. The proposed distinction from a full Lean extension is an enforceable, versioned execution profile, not a new syntax or kernel. Implement as a Lean extension where possible. If plain Lean plus libraries and code generation achieves the same outcomes, collapse unnecessary distinctions.

## Candidate architectures
1. Direct emitters from Lean surface syntax: quick demos but duplicated semantics and poor handling of elaboration, implicit arguments, overloaded operators, macros and proof erasure. Reject as semantic authority.
2. Lean-native frontend -> typed portable core -> target ASTs -> source emitters: recommended experiment; one meaning per accepted operation, many output languages. Separate model/reference evaluator and emitter.
3. Lean source -> existing Lean compiler IR -> targets: reuse mature lowering, but version-sensitive internal IR, runtime representation and allocation assumptions reduce portability. Evaluate as baseline and eventual Lean-native backend, not v0 authority.
4. Common WASM/LLVM -> target source: useful for native deployment and selected host bindings, but loses high-level types and idiomatic structures; LLVM poison/UB and WASM imports require semantics. Not a general source-to-source proof shortcut.
5. Lean-embedded libraries only: strongest simplification baseline; a separate .ps extension may be merely a transport convention. Compare same task and evidence.
6. Per-language independent transpilers: avoid N semantic implementations; factor shared legalization, use independent validation for target-specific rules.
7. Translate existing Rust/C to Lean via external tools: useful interoperability and competitor, not primary direction. Avoid claiming arbitrary reverse translation.

## Recommendation
Start with one pure source module emitted as .lean, .c, .rs, .js and .py; add .cpp and .php after the shared semantic slice succeeds. Keep all targets experimental until their acceptance gates pass; aim for C and Lean first in assurance. A broad emitter can be useful while only one backend has formal coverage. Do not require seven full languages, full Lean syntax support or self-hosting before a pilot. See TRANSPILER-FIRST, PORTABLE-CORE, TARGET-MATRIX, ASSURANCE and EXPERIMENTS.

## Tradeoffs
Readable generated code is valuable for interop, audits and existing build systems; it may conflict with tight performance or uniform machine representations. Favor correctness and readable code first; optimize only with validation. Runtime-free is profile-dependent, not universally possible. Common core is an intentional subset; target-specific features must use explicitly declared profiles, never silently change behavior. The cost of maintaining backends grows with semantics, toolchains and tests; remove targets that lack demonstrated value.

## Unresolved decisions
Which source representation yields a checkable correspondence proof? Can ordinary Lean elaboration on .ps be used without staging surprises? How much proof automation can be admitted without compiler trust? Is structured core sufficient before CFG/SSA? Is C licensing/tooling compatible with desired assurance? Which target runtimes can be avoided? Which source profile yields measurable agent gains? Resolve via the staged experiments; no claims of unique novelty or proven guarantees.
