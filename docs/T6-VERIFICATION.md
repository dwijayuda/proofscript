# T6 verification — certified multi-target AST translation

T0–T5c approved. Owner explicitly approved T5c at 1596d71126ab371f5d5192ad7a5384a9432c0724, exact push 47980495837 and PR 47980504202 success. T6 only authorized. Implementation verified; READY_FOR_APPROVAL conditional on final documentation-review-head CI and preservation checks. No T7, production work or merge.

## Actual implementation and CI

- 527da9f28ef7611fd1ddfcc3c5fba22b5edda620 recorded owner approval.
- Initial C/JS proof candidate 6d0cf0135eb07b98d63f8b560220a841542e5c49 failed run 47981212360 (dependent induction binder and primitive rewrite elaboration). Added Wasm lowering in 2988cef228387f90c0babb322ca52e9f99a06ed0, run 47981335486 failed similarly plus Wasm branch/result simplification. Partial repair 50e38e9d26c4261ed0a9f1822fec5a8d8f3679a1 failed run 47981467709 (semireducible type map prevented implicit transparency rewriting; remaining Wasm result proof). No claim of first-attempt success. All repaired using explicit proof terms, reducible type maps and exact stack proof; no approved theory changed or theorem weakened.
- Full all-constructor structural proofs at ec2a397221b9d9868014fede87a673ee348bb77d, [push 47981614019](https://github.com/dwijayuda/proofscript/actions/runs/47981614019) passed.
- Added normalization, all-runs/behavior, total realization and named source property at 32a8b83f7676a0c0a74c5caa6f361162bac6f5f6, [push 47981795099](https://github.com/dwijayuda/proofscript/actions/runs/47981795099) passed.
- Complete implementation and tests at 3ff749752c86fe68ad33616f3898fe1f50f0ed07: [exact push 47982098483](https://github.com/dwijayuda/proofscript/actions/runs/47982098483) job 147193606174 and [PR 47982103882](https://github.com/dwijayuda/proofscript/actions/runs/47982103882) passed. Actual logs inspected: Lean 4.36.0 clean build (20 jobs), all eight defining-module audits, isolated unauthorized axiom negative control rejected, prior C/JS/Wasm probes and all T6 differential configurations pass. 46 new named theorems, 343 named theory theorems total. Certified.lean 805 lines (excluding trailing newline), 87 named declarations printed and 1992 namespace declarations audited in its defining-module sweep including imports/generated constants, not 1992 new theorems. No local Lean installation; actual pinned CI evidence, not a claimed local run.
- Main baseline c4a4004f7057905230c239290c43593326825363 and exact legacy tree 50298d9793c67156fca6b1521d069d8e2a0097d3 preserved. Compare approved T5c vs complete implementation: prior seven theory files, prior runtime fixtures, lean-toolchain and lakefile unchanged. New module import, audit whitelist addition and CI test step only; no removed gates, new packages or later-stage emitter.

## Actual theorem-level axiom inventory

46 named Certified theorems: 8 no reported axioms, 11 propext only, 27 propext/Quot.sound; no Classical.choice or unauthorized axioms in new theorem inventory. The fail-closed namespace sweep reports allowed standard axioms only. Pinned Lean kernel/library and CI bootstrap remain trust boundary; audit is not an independent verifier or full imported-library audit.

| Theorem | Reported axioms |
|---|---|
| c_lookup | none |
| c_cps_correct | propext, Quot.sound |
| c_correct | propext, Quot.sound |
| c_all_runs | propext, Quot.sound |
| c_defined | propext |
| j_lookup | none |
| j_cps_correct | propext, Quot.sound |
| j_correct | propext, Quot.sound |
| j_all_runs | propext, Quot.sound |
| j_defined | propext, Quot.sound |
| w_lookup | propext |
| w_stack_correct | propext, Quot.sound |
| w_input_good | propext |
| w_correct | propext, Quot.sound |
| w_all_runs | propext, Quot.sound |
| w_defined | propext |
| c_decode_roundtrip | none |
| j_decode_roundtrip | none |
| w_decode_roundtrip | propext |
| normalize_singleton | propext |
| c_behavior_iff | propext, Quot.sound |
| j_behavior_iff | propext, Quot.sound |
| w_behavior_iff | propext, Quot.sound |
| c_norm_iff | propext, Quot.sound |
| j_norm_iff | propext, Quot.sound |
| w_norm_iff | propext, Quot.sound |
| core_behavior_iff | propext |
| normalized_agreement | propext, Quot.sound |
| canonical_total | none |
| c_total | propext, Quot.sound |
| j_total | propext, Quot.sound |
| w_total | propext, Quot.sound |
| all_targets_iff | propext, Quot.sound |
| source_realizes | propext, Quot.sound |
| source_property | propext, Quot.sound |
| update_source_realizes | propext, Quot.sound |
| update_each_target | propext, Quot.sound |
| below_update_property | propext |
| update_property_transfer | propext, Quot.sound |
| c_mutant_rejected | none |
| j_mutant_rejected | propext, Quot.sound |
| w_mutant_rejected | propext |
| normalization_preserves_error | none |
| normalization_rejects_bad_value | propext |
| c_bad_unit_rejected | none |
| w_bad_bool_rejected | propext |

## Proof contracts and scope

- cProgram and jProgram produce actual C11.Body and ES2025.Body, with mapped typed environments, syntactic continuations and substitution. c_cps_correct/j_cps_correct generalize continuation result and substitution relation; all eleven Core.Term constructors proved by structural induction, not by examples or a source-evaluator wrapper. C uses explicit cast of int comparison/logical-not to _Bool, u32 operations; JS Number exact intermediate with >>>0 for every word add/sub, no coercion. C Unit zero sentinel, JS Unit null. No local allocation required because pure total expression substitution is semantics-preserving.
- wProgram produces actual Wasm1.Code from wCompile, with input-frame local.get and typed stack heights, operand order, isolated conditional arms, no frame writes. w_stack_correct: for all e, related substitution/environment, arbitrary height h and stack s, execution equals original frame and push of encoded source value onto s. Bind substitution may recompute or omit pure total terms; internal Unit is zero, final Unit result stack empty via drop. One initialized local per Core input, including zero for Unit; no verified module ABI. Noncanonical Bool rejected at result normalization. w_correct specializes to the function result arity 0/1.
- c_correct/j_correct/w_correct are universal evaluator equality (Wasm entire returned state), c/j/w_all_runs are biconditionals with exactly the canonical return. c/j/w_defined explicitly give existence, MustReturn and AllDefined. c/j/w_behavior_iff show singleton return behavior, not merely existential success.
- c/j/w_decode_roundtrip, normOutcome, normalized, normalize_singleton preserve normalization of valid outputs, retain nonreturn tags, map invalid decoding to error. c/j/w_norm_iff and core_behavior_iff characterize all observations. normalized_agreement proves mutual ObsEq Core/C, C/JS and JS/Wasm for every term and canonical input. Wasm local frame ignored only at observation normalization and separately proved unchanged.
- canonical_total and c/j/w_total instantiate T2 TotalRealizes: two-sided configuration coverage and all returns related by decoder. Admitted target configurations are exact images of total encoders, not arbitrary raw hosts. Every source input has a target configuration and every admitted target configuration a source witness. No vacuous target behavior. Actual runtime resource sufficiency, C ABI, JS numeric/host classification, Wasm valid module/engine and host normalization are external T5 preconditions. No theorem of full-language semantics.
- source_realizes/source_property compose T4 Corresponds for any actual named Lean definition with all normalized target observations. update_source_realizes uses Core.update_certificate for actual Core.sourceUpdate; update_each_target proves each individual target normalized observation iff returned sourceUpdate x limit for all x and limit. below_update_property proves actual sourceUpdate x limit = x-1 when not below; update_property_transfer proves all normalized target observations satisfy that property. No general Lean extraction; manual certificates as approved T4.
- c/j/w_mutant_rejected are kernel-checked counterexamples to semantic equality of wrong increment ASTs at x=0; not a general executable validator. Normalization negative cases reject C nonzero Unit and Wasm noncanonical Bool; failure tags preserved; two unsupported Core constructor negative checks. Existing T5 negative checks remain.

## Actual differential tests (not artifact proof)

tests/t6/Probe.lean evaluates actual compiled C11/ES2025/Wasm1 ASTs through the independent target evaluators and decoders. tests/t6/scalar.c and scalar.mjs are independent handwritten counterparts, not emitted from certified ASTs. JS fixture uses real JS; Wasm fixture constructs actual binary modules with handwritten opcodes and validates/instantiates them in V8. scripts/check_t6.py independently computes integer results for 11 boundary values squared = 121 pairs and 512 seeded random pairs, 633 pairs total (duplicates possible). Eight result columns: inc, update, below, allowed true, allowed false, nested branch inside binary operand with Unit binding/shadowing, Unit result and Unit input. Unit return types checked in the real runtime fixtures (C zero sentinel, JS null, Wasm undefined JS wrapper for zero-result function). Same 633 pairs in every mode.

| Configuration | Pairs | Scalar comparisons | Result |
|---|---:|---:|---|
| Actual Lean C/JS/Wasm translated model ASTs | 633 | 15192 | PASS |
| GCC -O0 | 633 | 5064 | PASS |
| GCC -O2 | 633 | 5064 | PASS |
| Clang -O0 | 633 | 5064 | PASS |
| Clang -O2 | 633 | 5064 | PASS |
| JS default | 633 | 5064 | PASS |
| JS --jitless | 633 | 5064 | PASS |
| Wasm default | 633 | 5064 | PASS |
| Wasm --liftoff-only | 633 | 5064 | PASS |
| Wasm --no-liftoff | 633 | 5064 | PASS |
| Total | 6330 pair/configuration rows | 60768 | PASS |

15,192 translated-model results plus 45,576 real-runtime results. Lean test execution uses runtime/compiler and is finite testing, not proof; the universal AST theorem uses kernel-checked proofs separately. Runner versions observed in prior probe steps: GCC 15.2.0, Clang 21.1.8, Node v24.22.3 V8 13.6.233.17-node.63. JS modes share one engine, as do Wasm modes. No proof connecting handwritten source/binary fixtures to target ASTs, no verified artifact parser/encoder, no general native toolchain theorem. Prior C four configurations 593 pairs each, prior JS two 633 each and Wasm three 633 each passed separately.

## Acceptance gates

| Gate | Evidence |
|---|---|
| T0–T5c approvals | exact ledger and CI above |
| Research and scoped design | T6-RESEARCH.md primary sources, continuation/stack invariants, resource and reuse limits |
| Entire approved Core fragment actual AST lowering | cProgram, jProgram, wProgram, all eleven constructors |
| Compositional semantics | c_cps_correct, j_cps_correct, w_stack_correct |
| Definedness, all modeled runs, nonvacuity | c/j/w_all_runs, behavior_iff, defined, total |
| Heterogeneous representation and input coverage | decoders, round trips, canonical_total, three total realization theorems |
| Normalized observation agreement | normalized_agreement and exact behavior iff |
| T4 named source composition/property transfer | source_realizes, source_property, update_source_realizes, update_each_target, update_property_transfer |
| Adversarial controls | three wrong-target ASTs, invalid decoding, unsupported syntax, negative axiom control |
| Actual runtime differential tests | 60768 comparisons above, including actual translated AST evaluation; hand-written runtime fixtures not proof of emitted artifacts |
| Exact implementation CI/axiom audit | 47982098483 / 47982103882, inventory above |
| Protected baseline | exact legacy/main, unchanged earlier theory and fixtures, pin |
| Final reviewed head | verify final documentation commit CI before requesting approval |
| Owner approval | pending, T7 separately authorized only |

## Remaining limitations and next gate

All approved Core constructors covered; no claims for unsupported loops, calls beyond already-inlined named helpers, memory, IO, arbitrary Lean, general target languages, or context/ABI verification. Pure substitution can grow exponentially and change resource consumption; no cost or complexity equivalence. C/JS/Wasm semantic fidelity remains scoped to independent T5 models, not full normative specs. T7 must bind actual artifact text/bytes to proved target AST and source, replay/check certificate and reject mutations. No artifact emission, verified printer/parser/encoder, production CLI or merge in T6.
