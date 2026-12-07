# T4 verification report — typed executable Core and source correspondence

Date: 2026-12-08. T4 only authorized. Status: implementation verified; READY_FOR_APPROVAL conditional on successful final documentation-head CI and preservation checks. Owner explicitly approved T3 at a7a9f79eaf71a34f422db79cadd0f6ad638d0096, CI 47933215522 success. No T5, production compiler or merge authorization.

## Actual build and axiom evidence
Implementation fe8252a4411edffd904555f1b1daa688bf219449; exact run https://github.com/dwijayuda/proofscript/actions/runs/47935174275, job 147033787159, completed SUCCESS. Pinned Lean 4.36.0, Lake update, empty dependency assertion, clean build (12 jobs) and all defining-module audits succeeded. First attempt 9d7a118c76ea447cd2743d7c1ae38f1c8c211715 (run 47934962130) failed due to typeclass/coercion elaboration with folded Val and consequent failed proofs. Made Val reducible and clarified type annotations and reductions; no theorem proposition weakened or admitted. The first failed build's compiler-generated recovery placeholders were never accepted as checked proofs.

31 named Core theorems, 12 no reported axioms, 18 propext only, one propext and Quot.sound (sub_mod, arithmetic rearrangement). No unauthorized dependencies reported. Named theory theorem total 155 (21 Foundation + 64 Translation + 39 Example + 31 Core). The count is not a completeness metric. Audit explicit prints: Core 57 named declarations, Example 59, Foundation 30, Translation 112. Namespace-wide sweep counts 743/464/30/265 respectively, including overlapping imports and generated constants. The isolated temporary unauthorized-axiom fixture was rejected by the same namespace audit for the expected reason; this negative control is not an imported declaration or part of the assured theory. Source scan passed. Existing audit limitations remain: Lean kernel, standard library, axiom inspection (including upstream issue in T1 report), installer and hosted runner are trusted. No independent checker replay or complete audit of imported library implementation.

## Theorem inventory
All names in ProofScript.Core; actual #print axioms output.
| Theorem | Reported axioms |
|---|---|
| evaluates_sound | propext |
| evaluates_complete | propext |
| evaluates_iff | propext |
| evaluates_deterministic | propext |
| evaluates_total | propext |
| core_total_realizes | propext |
| add_mod | none |
| sub_mod | propext, Quot.sound |
| word_range | none |
| wordEq_correct | propext |
| wordLt_correct | propext |
| inc_corresponds | propext |
| below_corresponds | propext |
| update_corresponds | propext |
| allowed_corresponds | propext |
| proof_inc_corresponds | propext |
| proof_inc_irrelevant | none |
| update_relational_correspondence | propext |
| inc_certificate | propext |
| update_certificate | propext |
| correspondence_realizes | propext |
| source_update_realized | propext |
| wrong_inc_not_corresponding | none |
| increment_boundary | none |
| update_true_branch | none |
| update_false_branch | none |
| subtraction_wrap | none |
| unsigned_comparison_boundary | none |
| boolean_not_example | none |
| equality_example | none |
| unit_example | none |

## Core profile and actual source bindings
portable-scalar-v0: intrinsic Term Γ t, typed Var and Env, Bool, BitVec32 (Word), Unit; 11 constructors including typed variables, three literal forms, immutable binding, selected-branch conditional, Boolean not, modular add/sub, word equality and unsigned less-than. Separate structural evaluator eval and inductive Evaluates rules. Soundness, completeness, determinism and total evaluation established for every typed term/environment. Type preservation is intrinsic (result Val t), not a claim of a separately verified parser/typechecker. The Core behavior relation contains exactly the returned result in the defined pure finite grammar. core_total_realizes connects to T2 TotalRealizes. Logical termination is structural finite evaluation, not a resource bound or native execution guarantee.

| Ordinary named Lean declaration | Manual deep quotation | Checked correspondence |
|---|---|---|
| sourceInc | incCore | inc_corresponds, inc_certificate |
| sourceBelow | belowCore | below_corresponds |
| sourceUpdate | updateCore | update_corresponds, update_relational_correspondence, update_certificate, source_update_realized |
| sourceAllowed | allowedCore | allowed_corresponds |
| sourceProofInc (proof argument) | incCore | proof_inc_corresponds, proof_inc_irrelevant, word_range |

Definitions are ordinary Lean functions written without Core constructors. Their logical computation is related to the separately defined typed Core terms for all input values, not a generated replacement model. sourceUpdate calls sourceBelow/sourceInc, then binds and uses a value twice; helpers manually inlined. The actual proof is checked against original constants. Corresponds is indexed by function and environment encoding; correspondence_realizes lifts it to the earlier Realizes behavior contract. No automated source quotation, whole-Lean admissibility or name/bytes artifact binding; T7 and I1 later. No general proof erasure: proof_inc_corresponds establishes the unused proof argument can be omitted in this concrete example, and word_range ensures bound evidence exists for every word.

## Dependency closure and policy
Observed CORE_SOURCE_DEPS logs from defining module include actual type/body constants. The project-local closure was checked against the six named roots, rejecting other project-local references. Direct local edges (including Word alias):
- Word: no local dependency.
- sourceInc, sourceBelow: Word.
- sourceUpdate: Word, sourceBelow, sourceInc.
- sourceAllowed: Word, sourceBelow.
- sourceProofInc: Word, sourceInc.
Graph is acyclic by inspection; Core is finite after manual expansion. Imported direct constants in observed logs:
- Word: BitVec, OfNat.ofNat, Nat, instOfNatNat.
- sourceInc: HAdd.hAdd, instHAdd, BitVec.instAdd, OfNat.ofNat, Nat, instOfNatNat, BitVec.instOfNat.
- sourceBelow: Bool, Decidable.decide, LT.lt, Nat, instLTNat, BitVec.toNat, OfNat.ofNat, instOfNatNat, Nat.decLt.
- sourceUpdate: ite, Eq, Bool, Bool.true, instDecidableEqBool, HAdd.hAdd, instHAdd, BitVec.instAdd, OfNat.ofNat, Nat, instOfNatNat, HSub.hSub, instHSub, BitVec.instSub, BitVec.instOfNat.
- sourceAllowed: Bool, ite, Eq, Bool.true, instDecidableEqBool, Bool.false.
- sourceProofInc: LT.lt, Nat, instLTNat, BitVec.toNat, OfNat.ofNat, instOfNatNat, HPow.hPow, instHPow, instPowNat, instNatPowNat (bound occurs in proof parameter type).
These lists are observed direct references, not a full recursive external runtime audit. Pinned Lean logical primitive/type/instance library is the declared external boundary, no native overrides taken as proved. Computational local dependency closure checked for this fixed manual set; not a general whitelist or future automatic extraction admission algorithm. Reject arbitrary external/unsafe/opaque/partial runtime computation and unverified overrides in future assured extraction. All source definition axiom prints were audited; verify actual logs for details. No proof-only data erasure beyond specific checked case. No source language parser, Core serialization, ABI or source-file binding.

## Negative and boundary cases
Nine #check_failure controls in Core check out-of-scope variable, wrong variable type, Boolean arithmetic operand, word condition, mixed result branch types, Float, IO, absent division constructor, absent call constructor. They test intrinsic Core well-typedness/exclusions, not automatic rejection of arbitrary Lean source by a nonexistent extractor. wrong_inc_not_corresponding proves a mutated subtraction quote fails the actual source theorem at input zero. Closed increment/subtraction wrap, branch outcomes, unsigned comparison boundary, Boolean not, equality and unit checked. Negative axiom control passed. Add/sub modulo lemmas are general for every Word input; not merely closed test samples.

## Reuse and explicit decisions
T4-RESEARCH.md records selected current upstream theorem statements, licenses and version mismatches. No dependency adopted/copied. Trust-Lean MicroC conditional arithmetic/bridge proof is a serious T5a candidate but licensing grant needs confirmation (README MIT, absent LICENSE/API metadata in inspected tree); Peregrine partially verified Lean frontend and printer/axiom boundaries require separate analysis, frontend license unclear at inspected head; VeIR Apache-2.0 with LLVM exceptions deferred; CakeML BSD-3-Clause architectural precedent, no proof transfer. ProofScript MIT, Lean Apache-2.0. Minimal direct Lean intrinsic embedding plus manual quotation is selected for bounded scope, not measured superiority. No new call instruction: acyclic leaf helpers inlined with correspondence proofs. Checked add, products, recursive calls, arbitrary function registry, floats, division/shifts, effects, IO, memory, runtime/resource semantics deferred. T5 must model actual targets without defining them circularly in terms of Core.

## Gate-by-gate
| Gate | Evidence |
|---|---|
| Prior T3 approval | exact approved head, run 47933215522 |
| Reuse and licensing review first | T4-RESEARCH.md; selected upstream files/theorem premises, license limitations explicit |
| Minimal typed Core and coherent evaluator/semantics | Term, Var, Env, Val, eval, Evaluates, evaluates_sound/complete/iff/deterministic/total |
| Exact scalar operations | add_mod, sub_mod, word_range, wordEq_correct, wordLt_correct |
| Real named source correspondence | five per-declaration proofs and certificates, source_update_realized |
| Acyclic helper/dependency scope | checked project-local direct references and manual expansion, external boundary explicitly limited |
| Proof-only erasure/override policy | proof_inc_corresponds, proof_inc_irrelevant, word_range; documented logical/native split |
| Negative unsupported forms/axioms | 9 #check_failure fixtures, wrong_inc_not_corresponding, isolated negative axiom audit |
| Termination/valid input assumptions | typed environment and total finite structure, not runtime or resource theorem |
| Exact implementation CI and actual axiom inventory | run 47935174275, all named theorem reports above |
| Existing scope preservation | verify exact trees at final head; only new Core, import, expanded audit and documentation |
| Final review-head CI | required after this documentation commit; no premature approval |
| Handoff/PR | update at exact head |
| Owner approval | pending; T5a only after explicit approval |

No real target-language semantics or compilation, no automatic Lean extraction, no full proof erasure, no dependency adoption or merge. The research is a focused source/theorem/license review, not complete upstream proof replay, legal advice or empirical architecture comparison.
