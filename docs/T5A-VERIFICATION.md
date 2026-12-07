# T5a verification — C11 scalar semantics

Date: 2026-12-08. Scope: T5a only. T4 explicitly approved at 2d8fe224c023a64b4a324e99bcbc8201527583c3; exact CI 47935619691 success. No T5b/T5c/T6 or production authorization. Status: implementation verified; READY_FOR_APPROVAL subject to final documentation-head CI and preservation checks.

## Actual verification evidence
Implementation c281a1c13ef9dab9a6759b96328a25f34accb935; [run 47948653423](https://github.com/dwijayuda/proofscript/actions/runs/47948653423), job 147080641811, completed SUCCESS. Pinned Lean 4.36.0, genuine empty-dependency Lake manifest, clean build (14 jobs), defining-module axiom audit, isolated negative axiom control, real C11 conformance step all passed. Initial implementation f63fc350f1a705f04f13927d5fa9a3f932250c27 failed in run 47948472887 because local is a reserved Lean tactic-case identifier and a decoder proof needed explicit congruence; corrected without weakening propositions. Also tightened C probe guard to assert INT_MIN, in addition to INT_MAX, exact widths and rank assumptions.

49 new named C11 theorems: 28 no reported axioms, 13 propext only, 8 propext and Quot.sound. 204 named theory theorems overall (21 Foundation + 64 Translation + 39 Example + 31 Core + 49 C11), not a progress percentage. Audit printed 88 C11 declarations; namespace-wide sweep counts C11 1091, Core 743, Example 464, Foundation 30, Translation 265 (overlapping imports and generated declarations). No unauthorized axiom dependencies detected; same existing audit limitations and trusted Lean kernel/standard library/inspection/CI bootstrap as T1–T4. No independent external proof replay.

## Actual theorem-level axiom inventory
All names in ProofScript.C11; observed #print axioms outputs.
| Theorem | Reported axioms |
|---|---|
| bound_positive | none |
| promotion_preserves_value | propext, Quot.sound |
| common_bool_bool | propext |
| common_bool_u32 | propext |
| common_int_u32 | propext |
| common_u32_u64 | propext |
| flag_range | none |
| boolFlag_value | none |
| intFlag_value | none |
| truth_boolFlag | none |
| truth_intFlag | none |
| cast_bool_intFlag | propext |
| widen32_value | propext, Quot.sound |
| narrow_widen32 | propext, Quot.sound |
| widened_add_agrees | propext, Quot.sound |
| runs_sound | propext |
| runs_complete | propext |
| runs_total | propext |
| runs_deterministic | propext |
| behavior_defined | propext |
| word_roundtrip | none |
| word_roundtrip_reverse | none |
| word_rep_decodes | none |
| word_coverage | none |
| bool_rep_decodes | propext, Quot.sound |
| bool_coverage | propext, Quot.sound |
| add_bridge | none |
| sub_bridge | propext, Quot.sound |
| widened_add_bridge | propext, Quot.sound |
| eq_bridge | propext |
| lt_bridge | propext |
| not_bridge | propext |
| conditional_truth_bridge | none |
| unit_coverage | none |
| unit_decode_unique | none |
| signed_overflow_excluded | none |
| signed_in_range | none |
| add_max_wrap | none |
| sub_zero_wrap | none |
| add64_max_wrap | none |
| sub64_zero_wrap | none |
| narrowing_wrap | none |
| bool_cast_not_mod2 | none |
| compare_unsigned_max | none |
| compare_equal | none |
| not_nonzero | none |
| intflag_is_not_bool | none |
| sample_zero | none |
| sample_max | none |

## Model and proof boundary
Independent C11 bounded-Nat values (Fin indexed by scalar type), not a Core expression evaluator or a definition of target operators by the source semantics. Fixed profile: CHAR_BIT 8, int range [-2^31,2^31-1], uint32_t is exact-width unsigned int, uint64_t is exact-width unsigned long or unsigned long long, higher integer rank. Only nonnegative int values admitted in AST, including comparison and ! results; no signed arithmetic. C _Bool is 0/1. promote/commonType record the restricted type rules; promotedValue preserves value for this domain. AST is already typed and resolved: operators consume homogeneous unsigned operands, with explicit unsigned or Boolean casts; no arbitrary implicit conversions, general C typechecker or automatic admission of source text. wrap is a bounded mathematical constructor, not a general C signed or Boolean cast. castBool is nonzero test. Exact uint64_t addition/subtraction and narrowing are modeled; C uint32_t direct arithmetic and widened addition bridge proven. Comparison and ! yield int, then _Bool cast gives Core Bool encoding. Independent arithmetic semantics uses bounded Nat modulo, with subtraction offset before Nat subtraction. Core imported only to state and prove primitive relations; no compiler translation. Unit uses a zero uint32_t sentinel as a chosen ABI, not C void value; validity is zero only, unit_coverage and unit_decode_unique checked. 

Body is finite return/initialized fresh local/if-else tree; variables intrinsically scoped, initialized, read-only, no observable side effects. Function result types explicit; C return conversion assumed already resolved. All modeled paths return. Inductive Runs relation agrees with execute, existence and determinism proved, behavior_defined ties to T2 nonempty, must-return and all-defined. Expression evaluator total by structural recursion; no distinct reduction semantics for expression ordering, no resource bounds. The value semantics intentionally abstracts unspecified operand ordering, justified by finite pure read-only expressions; not a theorem about full C maximal runs. Conditional expression ?: not admitted; real C probe illustrates its promotion rule. No uninitialized objects, arbitrary signed integers, signed narrowing, signed arithmetic, shifts, division, multiplication, pointers, aliasing, memory, externs/calls, loops, effects, concurrency or arbitrary host behavior. signedAdd auxiliary mathematical range check illustrates excluded signed overflow, not a general signed C AST semantics. No parser, printer, AST/text equivalence or compiled executable theorem; C11 normative correspondence is documented clause mapping plus empirical tests, not formal derivation of ISO C semantics or mechanized equivalence with CompCert/Cerberus. T6 composes actual Core-to-C AST translation; T7 binds text.

## Primitive and representation results
| Requirement | Evidence |
|---|---|
| Width, promotion and common types | bound_positive, promotion_preserves_value, common_bool_bool, common_bool_u32, common_int_u32, common_u32_u64 |
| C Boolean conversion and int result | flag_range, boolFlag_value, intFlag_value, truth_boolFlag, truth_intFlag, cast_bool_intFlag |
| Unsigned casts | widen32_value, narrow_widen32, widened_add_agrees |
| Exact word representation | word_roundtrip, word_roundtrip_reverse, word_rep_decodes, word_coverage |
| Exact Boolean representation | bool_rep_decodes, bool_coverage |
| Unit sentinel | unit_coverage, unit_decode_unique |
| Arithmetic/comparison/negation primitive bridges | add_bridge, sub_bridge, widened_add_bridge, eq_bridge, lt_bridge, not_bridge, conditional_truth_bridge |
| Finite body semantics | runs_sound, runs_complete, runs_total, runs_deterministic, behavior_defined |
| Boundary and adverse fixtures | signed_overflow_excluded, signed_in_range, add_max_wrap, sub_zero_wrap, add64_max_wrap, sub64_zero_wrap, narrowing_wrap, bool_cast_not_mod2, compare_unsigned_max, compare_equal, not_nonzero, intflag_is_not_bool, sample_zero, sample_max; seven check_failure cases |

## Actual C compiler conformance (finite testing, not proof)
Handwritten tests/c11/scalar_probe.c, not generated code. Python runner scripts/check_c11.py checks ABI static assertions and C operator type assertions (_Generic), 81 edge pairs (nine values squared) + 512 deterministic pseudorandom pairs = 593 per configuration. Each row checks direct unsigned add/sub, widened add and narrowing, u64 add/sub on widened u32 operands, equality, comparison, !, _Bool conversion, conditional/local body, and explicit narrowing boundary against an independent mathematical Python integer oracle. C compiler flags -std=c11 -pedantic-errors -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all. Observed:
| Compiler (actual runner version) | Optimization | Input pairs | Result |
|---|---|---:|---|
| GCC Ubuntu 15.2.0-16ubuntu1 | -O0 | 593 | PASS |
| GCC Ubuntu 15.2.0-16ubuntu1 | -O2 | 593 | PASS |
| Ubuntu Clang 21.1.8 (6ubuntu1) | -O0 | 593 | PASS |
| Ubuntu Clang 21.1.8 (6ubuntu1) | -O2 | 593 | PASS |

2,372 pair/configuration executions of the same 593 distinct test pairs (random repeats possible); 11 checked output columns each. No UBSan failures in these executions. Full-range 64-bit max wrap is checked in Lean closed fixtures, not an exhaustive real-C 64-bit test. The toolchain is recorded, not pinned for native probes; host runner/toolchain/headers are separate trust assumptions. The probes compare to a separate integer oracle, not exported Lean execution or verified C translation, and do not prove general semantic fidelity or compiler correctness. No intentionally UB C code executed.

## Reuse decision
See T5A-RESEARCH.md for normative clause map and precise source links. CompCert 3.18 actual AST-to-Asm theorem and signed-overflow dialect difference inspected; selected semantics files have LGPL dual licensing, full compiler different commercial restrictions. Trust-Lean pinned MicroC unsigned agreement, comparison representation, shift convention, internal parser theorem and native-computation examples examined; license unresolved beyond README MIT and absent standalone LICENSE, Lean 4.26 vs 4.36. Cerberus semantics-by-elaboration literature consulted, no external implementation audit. No upstream code or dependencies adopted, no licensing legal opinion, no proof transfer from external frameworks. Narrow independent model justified for this scalar scope, not measured optimality. Revisit reuse in T6–T8.

## Gate report
| Gate | Evidence |
|---|---|
| T4 exact approval | approved SHA and run 47935619691 |
| Normative C version and independent subset | T5A-RESEARCH.md, C11.lean bounded Nat semantics independent of Core.eval |
| Width/promotions/conversions and excluded UB | ABI profile, promotion/commonType, cast and arithmetic lemmas, signed overflow fixture |
| Input/output value relations | word, bool, Unit coverage and decoders/uniqueness |
| Evaluation order, definedness, termination, exclusions | finite typed Expr/Body, Runs total/deterministic, behavior_defined; pure value scope, resource/host conditions explicit |
| Core primitive/value bridges | add/sub/widened add/eq/lt/not/truth all-input proofs |
| Adversarial boundaries | closed fixtures and seven check_failure cases |
| Actual toolchain finite conformance | 4 configurations, 593 input pairs per configuration; strict flags/UBSan, observed green |
| Reuse/licensing evaluation | precise upstream statements, no code adopted |
| Exact implementation CI and axiom audit | run 47948653423 and theorem inventory |
| Preserve prior theory and legacy | verify final exact tree; only C11, root import, expanded audit, conformance workflow/tests and docs intended |
| Final review-head CI | required before requesting owner approval |
| Handoff and PR | update against final head |
| Owner approval | pending; T5b only after explicit authorization |

No full C language or verified compiler claims. No T5b, T5c, T6, production development or merge.
