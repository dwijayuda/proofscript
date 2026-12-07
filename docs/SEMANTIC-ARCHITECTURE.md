# Semantic architecture research decision — candidate for review

> Latest D0 recommendation: [ARCHITECTURE-DECISION](ARCHITECTURE-DECISION.md) and [PROOF-PIPELINE](PROOF-PIPELINE.md) refine the earlier candidate: proof-producing source extraction, compositional certified canonical emission plus exact-text checking by default; independent reification and WASM witness optional. See [acceptance criteria](ARCHITECTURE-ACCEPTANCE.md). Earlier alternatives remain research comparisons. No implementation authorized.

Date: 2026-12-08. D0 documentation only. No implementation or dependency adoption. This refines Option B and the transpiler-first proposal. Optimality is conditional on objectives and must be tested, not claimed as a theorem.

## Objective and constraints
Maximize defensible source-to-source correctness coverage, useful native artifacts, shared proof effort and Lean compatibility, while minimizing trusted code, duplicated semantics, runtime dependence and maintenance. Do not conflate semantic preservation with algorithm/specification correctness, native execution correctness, interoperability or security. Keep full Lean for reasoning and a restricted executable profile. A new proof kernel, full target-language formalizations and self-hosting are not prerequisites.

## Candidate architectures
| Architecture | Proof reuse | Native source outputs | Key cost / limitation | Recommendation |
|---|---|---|---|---|
| Compare stock compilers' WASM bytes | low | yes | unproved source bridges, compiler bugs, different runtimes and optimization, not necessary | testing/witness only |
| Verified target AST emitters | high per backend | yes | need target semantics and exact text correspondence | long-term strong route |
| Common core + independent restricted target reification + checked equivalence | high for generated subset | yes | reifier soundness and parser coverage are essential | preferred research candidate |
| Shared verified WASM artifact + host bindings | high for shared logic | wrappers only | runtime/ABI/host correctness, not native implementation equivalence | complementary deployment mode |
| Verified Lean extraction to existing verified compiler (CompCert/CakeML/CertiCoq family) | high within supported path | limited | cross-prover evidence, licenses, extraction and representation | investigate for C/native/WASM assurance |
| LLVM/MLIR IR as semantic authority | high for compatible lowerings | limited | undefined behavior/poison, managed-language bridges, lost high-level representation | optional lower-level proof tools |
| Full formal semantics of all languages | potentially high | yes | many large independent research projects | reject as prerequisite |

No numerical score without measurements. The core plus independent reification candidate is selected for research because the transpiler controls emitted syntax; proving a small subset per target is enough to support exact generated modules. A Wasm-based subset reifier is one alternative; compare with a typed bitvector semantic IR. If an existing Lean framework already meets requirements, use or extend it rather than duplicate.

## Two tracks, one semantic authority
A. Native source mode: admitted Lean declaration -> Core -> target AST -> target bytes; independently read exact target bytes and derive a target-subset AST, then certify reification into a common semantic calculus. Check that its denotation agrees with Core. Output .c/.cpp/.rs/.go/.js/.php/.py etc. Claims cover modeled source, not stock compiler binaries unless separately justified.
B. Shared executable mode: Core -> proved/validated Wasm subset -> exact .wasm module; host language bindings call same artifact. WIT / Canonical ABI may support richer interfaces later. Wrappers must validate input, error and resource contracts. This is not native algorithm transpilation; it avoids multiple implementations but adds runtime requirements.
C. Optional execution cross-check: compile supported native sources to Wasm/LLVM and independently compare behavior with the certified reference, or differential-test in actual native runtimes. Do not upgrade evidence without semantic bridges.

## Architecture layers
1. Lean frontend: use Lean's parser/elaboration. Surface .ps can be Lean-compatible file alias; actual user definitions remain authority. Full proof domain; restricted executable dependency closure.
2. Source correspondence: shallow Lean definitions -> checked deep quotation, or deep core construction -> Lean callable meaning by definition. Investigate both; prefer deep-by-construction for assurance and check shallow extraction with theorems about actual definitions. A generated unrelated model/proof is not acceptable.
3. Core: small typed structured language, mathematical denotation and operational behavior. Initial pure, total Bool/BitVec32, explicit operations, acyclic calls. Proof-only terms erased by justified correspondence. Specs may use full Lean.
4. Semantic validation IR (SVIR, provisional name): first-order typed bitvector/Boolean expression DAG with lets and conditional selection, explicit inputs and results. Reuse Core directly if it suffices; do not create another representation just for branding. Later introduce state/trace/memory IR only with proof need. It is not LLVM or Wasm by default.
5. Emitters: untrusted or verified; one backend per grammar/profile, minimal helpers, no hidden target behavior. Emitters may use target-specific idioms only with sound rules.
6. Independent reifier/checker: consumes exact generated bytes, validates grammar/ABI/helper identity, builds target AST and a certificate of target-to-SVIR correspondence under actual language semantics. Prove or validate parser binding; if parser trusted, record it. Never trust emitter metadata or a hash in lieu of parsing. Fail closed on unsupported syntax, aliasing, imports or dependency changes.
7. Equivalence engine: kernel-checked structural identity after sound normalizations, symbolic proof, checked SAT certificates, or simulation theorem. Return proved, disproved (counterexample), unsupported, or unknown; never equate unknown to success.
8. Evidence: compose source, core, target and optional machine/host proofs; manifest binds exact source closure, AST/bytes, profile, theorem, axioms, helper and toolchain versions. Independently replay.
9. Execution: stock compilers/runtimes remain assumptions; optional verified native/Wasm backend strengthens separate layer. Use actual target toolchains for conformance and adversarial tests.

## Why common semantics scales
For n targets, a hub uses one source-to-core proof and n core-to-target (or target-to-core) relations, instead of pairwise n(n-1)/2 equivalence relations. It does not remove the n target bridges. A shared formal specification avoids N separate language implementations; target-specific facts remain necessary. Two targets inherit cross-equivalence only for shared profile and compatible assumptions/observations. Runtime wrappers are additional bridges.

## Selection criteria
Compare proof code and trusted LOC by category, proof/checker replay time, supported/rejected constructs, emitted source readability and integration effort, exact-text fidelity, target runtime dependencies, counterexample quality, actual performance, and incremental cost of adding a backend. Require same source, specification and coverage. A simpler Lean library is a legitimate winning outcome. No implementation until user authorizes after D0 review.
