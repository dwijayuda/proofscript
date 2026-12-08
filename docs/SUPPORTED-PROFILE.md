# ProofScript portable scalar profile PS-Scalar-0.1 — T8 freeze candidate

Status: theory closeout candidate, subject to T8 exact-head verification and owner approval. This document supersedes historical aspirational profile descriptions only for public claims about implemented theory. No production compiler or I1 authorization.

## Admitted source and observable contract

- Lean toolchain 4.36.0, no external Lake packages. Logical source is an ordinary mathematical Lean definition; a checked Core.Corresponds certificate binds the exact function, explicit input encoder and intrinsically typed Core term. No automatic source admission/extraction is implemented. Full Lean remains usable for specifications under the permitted axiom policy; executable subset is separate.
- Types: Bool, Word = BitVec 32 (modulo 2^32, unsigned comparison), Unit. Finite first-order argument environment, one typed result. Terms: var, boolean, word, unit, bind, branch, bnot, add, sub, eqWord, ult. No free undeclared variables. Binding pure and immutable, branch selects one arm. Acyclic calls only by explicit certified inlining, not a Core call constructor. Proof argument erasure proved only for sourceProofInc; no general dependent erasure.
- Every admitted Core term has a finite deterministic modeled result. All three canonical AST translations preserve every modeled observation under canonically encoded configurations. Both directions of input coverage use exact images of encoders, not arbitrary host input admission. Resource sufficiency, faithful target implementation and exact compilation configuration are external requirements.
- No user-defined recursion, loops, general Nat/Int arithmetic, floating point, signed word arithmetic as a portable operation, multiplication/division, arrays, memory, records, strings, mutation, higher-order computation, exceptions, IO, concurrency, OS interfaces, FFI, real-world effects, separate linking, arbitrary Lean code, open-context equivalence or security/constant-time guarantees. Future support requires new definitions and proof obligations, not syntax-only additions.

## Targets and exact artifact evidence

| Target | Normative reference and representation | Canonical evidence |
|---|---|---|
| C11 | N1570/C11 scalar already-resolved subset; uint32_t compatible with unsigned int, int max INT32_MAX, Bool _Bool 0/1, Unit sentinel uint32_t zero; standard headers and lexical/preprocessing assumptions | Structural target Body, explicit casts, exact UTF-8 text, declarative canonical grammar, external parser/elaboration explicitly conditional. Native GCC/Clang tested, not verified. |
| ECMAScript 2025 | ECMA-262 16th ed; finite integral Number u32, exact sum/difference in range, >>>0; Bool genuine Boolean, Unit null; no object/coercion/negative zero at interface | Structural Body, ES module exact UTF-8 text, canonical grammar, external parser/elaboration conditional. V8 tested, not verified. |
| Wasm Core 1.0 | W3C 2019 Recommendation; i32 word bits, Bool 0/1, Unit input zero and no result, valid initialized parameter frame, no imports or memory | Actual typed Code; one-function canonical module, five-byte u32/i32 LEB, length/grammar proof, exact bytes, certificate-indexed modeled behavior. T8 adds independent byte decoder/interpreter theorem for unary add-one artifact and integer decoder roundtrip. Arbitrary module parse uniqueness/native engine fidelity not proved. |

Only canonical outputs accepted; formatting, equivalent different encoding, reordered AST or metadata may be rejected. Artifact.fits checks Wasm u32 section/body lengths and result arity, not physical memory feasibility or native compiler resource availability. Standalone registry replay is restricted to six named sources (inc, update, below, allowed, unit, nested) and 18 target pairs; sourceProofInc is a T4 theorem demonstration only, not a seventh emitted fixture. Generic structural AST theorems cover all Core terms; generic artifact check/grammar proofs cover canonical target syntax, but generic user-source certificate issuance and admission are I1 work. New T8 independent decoder is narrower than the generic T7 Wasm grammar: one i32 parameter/result, local.get 0, five-byte i32.const, add/sub, end and exact framing. It does not accept arbitrary valid Wasm.

## Assurance levels (frozen labels)

**M — machine-checked mathematical:** proposition established in Lean, exact modeled domain and hypotheses mandatory. **C — conditional:** external premise not mechanically discharged. **E — empirical:** actual execution/conformance tests, not universal proof. **H — host check:** exact filesystem/Git comparison by trusted adapter, not a theorem of filesystem integrity. **N — not established.**

| Claim | Level | Evidence / boundary |
|---|---|---|
| Relational refinement, property transfer, witness equivalence | M | Foundation/Translation/Example; nonempty, coverage, decoder and adequacy hypotheses explicit; no automatic hyperproperty preservation |
| Typed Core totality and result correspondence | M | Core.Evaluates, evaluator sound/complete, exact named certificates |
| All Core constructors compile to real restricted C/JS/Wasm ASTs | M | Certified.c/j/wProgram and generalized preservation proofs |
| All modeled executions return same logical value | M | Certified all-runs, behavior_iff, normalized_agreement and total realization |
| Native/host configurations universally valid | N | only canonical inputs; T5 admission models are not actual wrappers |
| Canonical byte equality and grammar membership | M | Artifact checkBytes, checkBundle, text and binary grammar theorems |
| Exact C/JS external parser resolves to required AST | C | explicit parser-agreement premise; no native parser proof |
| Wasm restricted canonical grammar has required AST | M | ModuleGrammar derivation; certificate-selected AST, not arbitrary decoder completeness |
| Independently decoded increment bytes compute sourceInc | M | Closeout.unaryDecode/unaryRun/independent_inc_bytes; literal-byte replay; narrow exact grammar |
| All Wasm canonical artifacts independently decoded | E | separate Python parser/interpreter over actual files; not mechanically verified |
| Different ASTs/source types cannot share bytes | N (false) | Closeout different_ast_same_bytes, c_bytes_not_source_type_identity |
| Source and theorem identity, manifest field mutation rejection | M | closed registry, exact bytes, checker soundness and negative proofs |
| Actual local source closure equals approved revision | H | independent Git object comparison, reviewed revision envelope and source file content checks |
| Stored project proofs rechecked in fresh kernel environment | M (same kernel) | pinned Lean leanchecker --fresh ProofScript; not an independently implemented kernel or hostile-code sandbox |
| Exact observed files checked in new proof process | M + H | adapter reads bounded ordinary files as numeric literals; fresh build; trusted OS and selected revision |
| Actual emitted C/JS/Wasm files yield expected values | E | nine runtime modes, bounded oracle tests, shared V8 engine |
| Native binary correct for every input / full language correctness | N | external compiler/parser/linker/runtime/resource bridge |
| General Lean extraction, self-hosting, optimization correctness | N | future separate approvals |

## Reproduction and trust

Use a trusted, reviewer-selected clean checkout at the exact reviewed SHA with full history, pinned Lean and standard toolchains. Run lake update; lake clean; lake build; lake env leanchecker --fresh ProofScript; python3 scripts/audit_theory.py; python3 scripts/check_c11.py; python3 scripts/check_es2025.py; node tests/wasm1/scalar_probe.mjs (default and two tier flags); python3 scripts/check_t6.py; python3 scripts/check_t7.py; python3 scripts/check_t8.py t7-evidence; lake env lean --run tests/t8/Growth.lean. Standalone bundle verification: python3 scripts/replay_t7.py PATH on matching revision, rebuilds before checking and does not modify supplied bundle. Do not execute untrusted Lean code or import producer .olean, proof script, binary executable, or project dependencies. Fresh replay uses numeric byte literals only. Published proof snapshot is informational and ignored by replay. Host files assumed quiescent and trusted filesystem; path guards do not defend all races, hardlinks or malicious OS. The trusted checkout, toolchain provenance, standard library and original mathematical statement, Git DB and file adapter, external normative grammar/model adequacy and actual native tools are separate trust layers. No cryptographic signing, sandboxing, TOCTOU protection or independently implemented kernel claim.

Public claim: “ProofScript is a Lean-native research prototype with machine-checked semantic preservation from a pure Bool/U32/Unit Core into restricted C11, ECMAScript 2025 and Wasm 1.0 ASTs, canonical artifact evidence, and independent exact-byte replay for a fixed named-source corpus. It has conditional external parser/native assurance and empirical runtime tests.” Never shorten to “all generated software is correct,” “mathematically verified C/JS/Wasm execution,” “all Lean functions transpile,” or “same Wasm bytes prove equivalence.” 
