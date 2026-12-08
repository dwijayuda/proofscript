# T5b verification — restricted ECMAScript 2025 semantics

Date: 2026-12-08 (WIB). Scope: T5b only. Owner explicitly approved T5a at 63e3883c24335e038bc3adb2e660e01b75ba7be0, exact CI 47949086066 success. No T5c/T6 or production authorization. Status: implementation verified; READY_FOR_APPROVAL conditional on final exact documentation-head CI and preservation checks.

## Actual verification evidence
Implementation baec2ed69e12314b8a874511bba2d451a9b5599f; [run 47954006835](https://github.com/dwijayuda/proofscript/actions/runs/47954006835), job 147099170651, completed SUCCESS. Pinned Lean 4.36.0, genuine empty-dependency manifest, clean build (16 jobs), defining-module axiom audit, isolated negative axiom control, existing C11 probes and new JavaScript probes all passed. Initial implementation f78c5f2102506bd6d56d832c6767360f4e3b9e16 failed in run 47953843173 in host_word_accept_sound because simp had already converted the conditional to an existential witness. The proof was repaired without weakening the theorem; two specification clause references corrected. No false claim of first-attempt success.

48 new named ES2025 theorems: 13 with no reported axioms, 5 propext only, 27 propext/Quot.sound, 3 propext/Classical.choice/Quot.sound. 252 named theory theorems overall (21 Foundation + 64 Translation + 39 Example + 31 Core + 49 C11 + 48 ES2025); count is not a completion percentage. Explicit prints: ES2025 83 declarations; namespace sweep 1174 declarations including imports/generated constants. All defining modules audited, only the permitted standard axioms observed, isolated unauthorized axiom rejected. Audit relies on Lean kernel/standard library/inspection and CI bootstrap, not an independent verifier or complete audit of imported implementation. See T1 report for known audit limitations.

## Actual theorem-level axiom inventory
Names in ProofScript.ES2025, observed #print axioms output.
| Theorem | Reported axioms |
|---|---|
| normalize_magnitude | propext, Quot.sound |
| exact_magnitude | propext, Quot.sound |
| exact_number_representable | propext, Quot.sound |
| add_number_bound | propext, Classical.choice, Quot.sound |
| sub_number_bound | propext, Classical.choice, Quot.sound |
| add_number_exact | propext, Quot.sound |
| sub_number_exact | propext, Quot.sound |
| uint32_identity | propext, Quot.sound |
| uint32_idempotent | propext, Quot.sound |
| runs_sound | propext, Quot.sound |
| runs_complete | propext, Quot.sound |
| runs_total | propext, Quot.sound |
| runs_deterministic | propext, Quot.sound |
| behavior_defined | propext, Quot.sound |
| word_roundtrip | none |
| word_roundtrip_reverse | none |
| word_rep_decodes | none |
| word_coverage | none |
| bool_coverage | none |
| bool_rep_decodes | none |
| unit_coverage | none |
| unit_rep_decodes | none |
| add_bridge | propext, Quot.sound |
| sub_bridge | propext, Quot.sound |
| eq_bridge | propext |
| lt_bridge | none |
| not_bridge | none |
| condition_bridge | none |
| host_word_accept | propext, Classical.choice, Quot.sound |
| host_word_reject_range | propext, Quot.sound |
| host_word_accept_sound | propext, Quot.sound |
| host_word_reject_coercion | propext, Quot.sound |
| host_bool_accept | propext |
| host_bool_no_truthiness | propext |
| host_unit_accept | propext |
| host_unit_no_undefined | propext |
| raw_sum_not_wrapped | propext, Quot.sound |
| raw_difference_negative | propext, Quot.sound |
| max_add_wrap | propext, Quot.sound |
| zero_sub_wrap | propext, Quot.sound |
| max_plus_max | propext, Quot.sound |
| unsigned_max_comparison | none |
| strict_equality_example | none |
| reject_out_of_range | propext, Quot.sound |
| reject_negative | propext, Quot.sound |
| sample_true | propext, Quot.sound |
| sample_false | propext, Quot.sound |
| sample_max | propext, Quot.sound |

## Normative and model boundary
Pin ECMA-262 16th edition (2025), not current/latest spec. T5B-RESEARCH.md maps named clauses. Mathematical values are U32 = Fin(2^32), ExactInt = signed Int strictly between ±2^53, Bool and a singleton NullValue for Unit. The word and exact indices are refinement domains of actual JS Number, not new runtime types. For every positive n<2^53, normalize_magnitude inductively constructs normalized significand m, exponent -e with 2^52 ≤ m < 2^53, 0 ≤ e ≤ 52, m=n*2^e. Zero separate; sign of nonzero given by original integer. exact_number_representable derives this for absolute magnitude of every admitted exact integer. The operands and exact mathematical result of U32 add/sub are representable: sum in [0,2^33), difference in (-2^32,2^32). Given normative round-to-nearest ties-even rule, representable exact result does not round; +0 admitted, -0 excluded at input and zero sums/differences of nonnegative integers produce +0. The binary64 witness is a constructive mathematical dyadic representation, not a verified binary64 encoding/rounder or a mechanized IEEE754-to-ECMAScript bridge.

ToUint32 on finite integral Number: ToNumber and truncation identity on domain, modulo 2^32 as Int.emod; not JS % (signed remainder). unsignedShiftZero is ToUint32 with fixed count zero, not a general shift operation. Arithmetic intermediate is not normalized until explicit shift. Identity and idempotence proved, all-word add/sub correspondence with independent Core BitVec32. Strict Number equality and less-than on admitted U32; actual JS Boolean negation and condition test only on primitive Boolean. No coercive equality or implicit ToPrimitive. Word coverage and decode roundtrip both directions; Bool equality representation; Unit represented by actual null, not undefined. Unit and Bool cover and decode checked. No arbitrary floating-point operations, negative-zero arithmetic, NaN/infinity/fractional operations, multiplication, division, variable shifts, strings, BigInt, Symbol, objects, effects, globals, property access, calls, eval, loops, recursion, arbitrary lexical scope or exceptions.

Independent typed post-admission Expr/Body and Env: immutable bindings, selected branch, return, pure primitive expressions. Finite structural evaluation; Runs relation agrees with execute, total/deterministic, behavior_defined under admitted grammar. No circular Core.eval definition or compiler translation. No full operational trace/time/space semantics or proof of all actual JS runs; host/engine conformity and resource assumptions remain. No parser, printer, source AST/text fidelity, generated file or real compiler theorem. T6/T7 later.

## Host admission and adversarial boundaries
HostValue is an abstract classification of runtime primitive categories, not a full JS value model. Faithful classification of finite integral Number excluding -0 assumed; admitWord validates unsigned range and refuses all other tags, accept_sound and accept/reject theorems. Bool accepts primitive Boolean, not truthiness; Unit accepts null, not undefined. Rejection policy for -0 intentional; a later explicit normalization policy may differ. Real guard in test probe uses unmodified Number.isInteger/Object.is and typeof; no theorem connecting all host classification to this test guard, no production wrapper. Out-of-profile runtime examples test signed remainder, signed bitwise conversion, precision loss at 2^53 and max-word multiplication, string concatenation/loose equality, negative zero, NaN/infinity/fractional unsigned conversion and BigInt shift exception. These demonstrate reasons for exclusion, not admitted semantics. Nine check_failure fixtures and boundary theorems verified; no proof that arbitrary source is rejected by an extractor.

## Primitive/operational gate evidence
| Requirement | Evidence |
|---|---|
| Binary64 exactness | normalize_magnitude, exact_magnitude, exact_number_representable, add/sub_number_bound, add/sub_number_exact |
| ToUint32 and >>>0 | uint32_identity, uint32_idempotent, max_add_wrap, zero_sub_wrap, raw_sum_not_wrapped, raw_difference_negative |
| Core primitive correspondence | add_bridge, sub_bridge, eq_bridge, lt_bridge, not_bridge, condition_bridge |
| Representation and coverage | word_roundtrip/reverse, word_rep_decodes, word_coverage, bool_coverage/rep_decodes, unit_coverage/rep_decodes |
| Finite modeled execution | runs_sound, runs_complete, runs_total, runs_deterministic, behavior_defined |
| Host restrictions | host_word_accept, host_word_reject_range, host_word_accept_sound, host_word_reject_coercion, host_bool_accept/no_truthiness, host_unit_accept/no_undefined |
| Adversarial typed syntax and boundary cases | nine check_failure fixtures; raw vs wrapped arithmetic, maximum comparisons, invalid range, sample_body branches and runtime probes |

## Actual conformance (finite testing only)
Handwritten tests/es2025/scalar_probe.mjs and scripts/check_es2025.py; 11 boundary values squared = 121 edge pairs plus 512 seeded pseudorandom pairs = 633 input pairs per mode, 1,266 pair/mode executions (same 633 input pairs, repeats possible). Each row checks raw sum/difference, normalized add/sub, strict equality, less-than, negation of equality, conditional value, sample body, null. Independent Python integer oracle, explicit output type checks, runtime input guard and extra boundary assertions; no mismatch. Observed Node v24.22.3, V8 13.6.233.17-node.63:
| Mode | Pairs | Result |
|---|---:|---|
| default | 633 | PASS |
| --jitless | 633 | PASS |
These are two modes of the same engine, not independent JS implementations or full ECMAScript conformance; Node runner version recorded, not pinned. Test oracle is independent Python arithmetic rather than exported Lean execution. Actual C11 GCC/Clang regression tests also passed, all four configurations with 593 pairs. No Test262 suite run, no actual generated target code tested. 

## Reuse and licensing
T5B-RESEARCH.md records primary sources and inspected commits: JSCert/JSRef ES5 Flocq addition but subtraction/to_uint32/shift parameters and admitted comparison; BSD two-condition text; ESMeta spec extraction and Scala host Double, BSD-3-Clause; KJS ES5.1-era executable semantics, license unresolved at inspected head; Test262 BSD terms/third-party rights caveat. No external code adopted, no complete external proof replay or legal advice. Independent model justified for narrow scalar domain, not a proof of optimal architecture. Potential future comparator ESMeta, independent engines and Test262 at later gates.

## Acceptance gates
| Gate | Evidence |
|---|---|
| T5a approval and exact prior CI | approved SHA and run above |
| Normative ECMAScript version and independent semantics | T5B-RESEARCH.md and ES2025.lean, explicit version and exclusions |
| Binary64 representability and exact ranges | all-input Lean lemmas, normalized dyadic witness, rounding boundary explicit |
| ToUint32 and coercion | mathematical modulo, exact integral domain, host admission and negative controls |
| Representation and primitive correspondence | all-input arithmetic and comparison/Bool lemmas, coverage and decoding |
| Operational scope/definedness/termination | typed finite Expr/Body and Runs, explicit host/resource boundaries |
| Existing formalizations and licensing review | inspected upstream sources, no dependency added |
| Adversarial boundaries | closed and negative Lean fixtures, Node probes |
| Actual runtime conformance | Node default and jitless 633 pairs each; C regression pass |
| Implementation exact CI and axiom audit | run 47954006835, theorem inventory above |
| Final reviewed head | exact final CI and preservation must be confirmed before owner approval |
| Handoff and PR | update at final head |
| Owner approval | pending; T5c only after explicit authorization |

No actual Core-to-JS translation, Wasm semantics, production code or merge.
