# T2 verification report — partial translations, operational obligations and certificates

Date: 2026-12-08. Status: READY_FOR_APPROVAL subject to successful exact documentation-head CI. T1 approved by owner at 3b5323dbf2bf78c80041c5215dddd6e5beb802ca, run 47927287800; T2 only authorized.

## Implementation and CI
Implementation commit: 25eae0bcdd16d45d99bda8e724dc73ed47375cc7. Exact-head run https://github.com/dwijayuda/proofscript/actions/runs/47929084307 (job 147012332340) completed successfully. Pinned Lean 4.36.0, clean Lake build (10 jobs), empty dependency assertion and defining-module audit passed. First implementation attempt fc91026d78e2cccc32133b62302824c298dcc83e failed in run https://github.com/dwijayuda/proofscript/actions/runs/47928832458: two Decidable synthesis failures for folded BoolRep and two simplification mismatches for encoded inputs. Repaired explicit reductions without weakening propositions. Added concrete one-step run model to demonstrate the operational contract. No T1 Foundation or T3 Example modifications.

## Theorem inventory (actual #print axioms)
39 named theorems in Translation.lean: 27 no reported axioms, 12 propext only; 35 new T2 theorems, 25 no reported axioms, 10 propext only. Existing four retained for backward compatibility. All names in ProofScript.Theory. 
| Theorem | Statement / role | Axioms |
|---|---|---|
| pass_correct_comp | Existing shared-input partial pass composition with admission premise | propext |
| validated_sound | Existing generic checker soundness on acceptance | propext |
| function_related_comp | Existing pure related function composition | none |
| realizes_property | Existing conditional behavior property transport | none |
| hetero_pass_id | Identity pass, equal input and observations | none |
| hetero_pass_comp | Dependent observation relation and shared configuration witness, with intermediate admission transfer | propext |
| hetero_pass_property | Property transport under linked input and observation bridge | none |
| coverage_comp | Bidirectional advertised input coverage composes | none |
| composite_input_factors | Relational composite admits intermediate witness | none |
| must_return_defined | All returns exclude stuck and undefined | propext |
| reported_total_runs | Adequacy, soundness, nonempty report and must-return imply run existence and all-run return | none |
| total_realizes_returns | TotalRealizes implies nonempty, must-return and definedness for valid related inputs | propext |
| total_realizes_property | Transport source properties to returned target values | none |
| total_realizes_actual_runs | With exact maximal-run model and target coverage, every valid target input has runs and every run returns | propext |
| bool_coverage | Boolean ↔ Nat representation has two-way input coverage | none |
| bool_not_related | Type-indexed pure negation preserves Bool/Nat representation | propext |
| bool_product_related | Product relation holds componentwise | none |
| table_check_sound | Acceptance implies concrete TableGood with coverage and total related returns | propext |
| table_accepts_not | Accept valid negation table | none |
| table_accepts_id | Accept valid identity table | none |
| table_rejects_changed_entry | Reject mutated table entry | none |
| table_rejects_wrong_source | Reject table/certificate for different source selector | none |
| table_rejects_invalid_value | Reject invalid encoded value | none |
| table_invalid_input_error | Explicit error at invalid input 2 | none |
| table_not_good | Negation table satisfies semantic contract (name means NOT operation, not negated Good) | propext |
| table_acceptance_refines | Accepted table refines original mathematical selector | propext |
| table_step_exists | Initial step exists | none |
| table_final_no_step | Final state has no outgoing transition | none |
| table_runs_adequate | Each one-step run reported | none |
| table_runs_sound | Each report has a run | none |
| checked_table_all_runs_return | Accepted table on valid input has a run and all modeled runs return | propext |
| empty_domain_vacuous | N4: false precondition permits vacuity | none |
| empty_link_no_coverage | N4: empty relation fails nonempty advertised coverage | none |
| incompatible_inputs | N5: endpoint link with incompatible intermediate witnesses | none |
| admission_transfer_necessary | N6: shared-input passes may be correct separately but not composed without admission | none |
| hidden_divergence | N7: return-only model hides divergence and is not adequate | none |
| refinement_allows_undefined | N8: unconstrained relation admits UB | propext |
| filtered_errors_hidden | N9: filtering errors masks non-return behavior | none |
| vacuous_validators | N12: always accepting with True or always rejecting with False can be sound | none |

In-module explicit prints: Foundation 30 named declarations, Translation 74, Example 11. Namespace sweep counts (including generated declarations and overlapping imports): 30 Foundation, 227 Translation, 351 Example. Only empty dependencies and propext observed. Source token scan and allowlist passed; no unauthorized axiom dependencies detected. Existing T1 theory and T3 draft compile unchanged. The audit relies on Lean's inspection and kernel, not independent proof replay; see T1-VERIFICATION.md and its upstream imported-axiom reporting limitation. No external dependencies. Hosted Linux CI, pinned toolchain, installer/runner supply chain and standard library remain trusted. 

## Mathematical scope and residual limits
- HeteroPassCorrect is success-conditional; explicitly transfers admission. ConfigRelComp ties both observation bridges to same linked intermediate input. Its relation is an overapproximation of witnesses used by the proof; no universal claim that every possible witness is admitted. Factorization required for advertised endpoint relation; coverage composition is separate for relational composite, not arbitrary endpoint subset. Coverage does not imply an inhabited advertised domain if both sides empty. Neither correctness nor checker soundness guarantees success.
- Outcome has distinct return/error/stuck/undefined/diverged/exhausted tags. Defined excludes stuck/undefined but allows other nonreturns. Adequacy and soundness require a supplied maximal-run model; every relevant run must be included. The theorem is conditional, not proof of adequacy for arbitrary languages. TableStep is a closed one-step example: one successor exists, final states cannot step; TableRuns lists exactly terminal outcomes. No full infinite traces, fuel adequacy, concurrency, scheduler or fairness model. T2 uses pure total profile; full operational simulation postponed to a justified capability.
- Type-indexed relation uses Bool/Nat, products and total pure function arrow; no fundamental theorem for an actual language, heap worlds or higher-order contextual security. Encoded functions restricted to related inputs. 
- Table checker accepts identity/negation for all two logical inputs and their valid encodings, with positive and negative cases checked by Lean. Concrete theorem links actual source selector and supplied table, and shows every run returns under admitted inputs. Invalid input 2 has explicit error; not a claim of arbitrary external host validation. The checker handles finite candidates, not actual source text or compiler binaries. No T3 witness expansion, production compiler, target languages or artifact verification.
- N4–N9 and N12 are checked in the restricted contracts. N17/N18 are research counterexamples discussed in T2-RESEARCH.md (hyperproperties and forward simulation), not new checked general transition/security results. T3 owns N10/N11 and witness instantiation; T4+ actual language models. No theorem of real C/JS/Wasm execution or optimal architecture.

## Gate-by-gate
| Gate | Evidence |
|---|---|
| T1 approval and exact prior CI | Owner explicitly approved exact T1 commit; prior run success |
| Research and coherent specification | T2-RESEARCH.md, primary references, explicit limitations |
| Partial translation identity/composition | hetero_pass_id, hetero_pass_comp, composite_input_factors |
| Admission and shared input witness cannot be omitted | incompatible_inputs, admission_transfer_necessary |
| Separate input coverage and property transport | coverage_comp, bool_coverage, hetero_pass_property, total_realizes_property; N4 |
| Operational observation interface and nonvacuity | Outcome, ExecutionAdequate/Sound, reported_total_runs, total_realizes_returns, total_realizes_actual_runs; N7–N9 |
| Concrete operational instantiation | table_step_exists, table_final_no_step, table_runs_adequate/sound, checked_table_all_runs_return |
| Base/product/function representation relations | RepType, ValueRelated, bool_coverage, bool_not_related, bool_product_related |
| Sound concrete validator and nonvacuous acceptance/rejection | table_check_sound, table_acceptance_refines, positive/negative theorems; N12 |
| Clean exact implementation-head CI and theorem audit | run 47929084307, table above |
| Final review-head CI | Must verify after documentation commit; no premature approval |
| Preserve T1/T3, legacy, main | Verify actual trees; only Translation.lean and docs changed in T2 |
| Documentation and PR | This report, T2-RESEARCH.md, STAGE-HANDOFF.md, draft PR #3 |
| Owner approval | Pending; stop and request T3 only after exact head CI |

All design and implementation gates are satisfied at the implementation head. Final docs-only head needs fresh CI. No merge and no T3 authorization. 


**Historical report:** the original T2 review head passed run 47929537129. Subsequent owner-requested T2 hardening is recorded in [T2-ADVERSARIAL-REVIEW.md](T2-ADVERSARIAL-REVIEW.md); its theorem counts and N17/N18 evidence supersede earlier totals and pending counterexamples. Preserve original evidence at its exact commit.
