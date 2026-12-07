# T2 adversarial review and strengthening

Status: implementation verified; final documentation-head CI condition remains; owner explicitly requested further T2 review, not approval or T3 authorization. Baseline 70fa99bee5c43e23df05043d41a7273256b93397, exact CI 47929537129 passed. T0 and T1 approvals retained. No T3 work.

## Findings
The earlier 39 Translation theorems are valid within their statements, but the following stronger claims were not established. Additive hardening preserves the existing API.
- HeteroPassCorrect covers linked admitted inputs on success; allows empty behavior and compiler refusal. ConfigCoverage may be vacuous on two empty domains. New PassSupport requires inhabited source admission for each successful artifact, two-way coverage, target nonempty and explicit target property on every admitted configuration. SupportedPass combines with refinement. Its composite uses relational composite input links, not an arbitrary subset. PassAvailable separately asserts compiler success on a requested source domain; availability composition requires transfer of request. These are proof obligations, not guarantees of arbitrary implementation.
- TotalRealizes permits arbitrary output relations. A relation that identifies different logical values cannot justify a unique decoded result. DecodesRelation records a separately justified partial decoder; new all-run theorem connects actual return values to the original mathematical function. Input aliases likewise require separately justified input decoder or observational invariance; no universal injectivity requirement for all languages. BoolRep is decoder-sound on valid encodings.
- Adequacy alone permits invented reports; exactness needs soundness and coverage of relevant maximal runs. Definedness permits divergence. Finite counterexamples demonstrate both. No arbitrary run model is certified by its own reporting theorem. The one-step machine is deliberately small; general transition/infinite-trace semantics remain deferred.
- Table checker completeness is meaningful on its finite exact TableGood relation: existence of an accepted certificate iff semantic correctness. Bind certificate selector explicitly; all invalid Nat inputs return an error, not merely sample 2. This is not a general equivalence decision procedure or proof-carrying artifact format. Actual run result decoding holds for accepted candidate tables.
- N17: per-input trace inclusion does not preserve equality of public behavior sets across secrets. N18: finite forward matching alone permits extra target behaviors; a trivial self-loop can be matched by zero target steps and no strict rank exists on it. These small counterexamples are not general simulation or security theorems. The final implementation adds explicit BranchStep forward/extra-step examples and an infinite LoopStep path matched by zero HaltStep transitions, with no strict natural rank possible.
- Research: Abate et al. https://doi.org/10.1145/3460860 distinguish heterogeneous trace relations/property maps and stronger hyperproperties; CompCert https://compcert.org/doc/html/compcert.driver.Compiler.html derives backward simulation with specific premises; Leroy/Grall https://xavierleroy.org/coindsem/ addresses divergence; https://llvm.org/pubs/2008-11-PASTE-CompilerValidation.html discusses per-run compiler validation. Focused literature recheck, not exhaustive audit. Observed implementation CI and theorem-level evidence are below.

No dependency, Foundation, Example or workflow changes intended. T2 readiness reopened until exact-head CI and revised report.


## Observed verification and gate report

Strengthened implementation commit cd5d426ca6112060c1f4691aadff1b1ba88ff88d; [exact implementation run](https://github.com/dwijayuda/proofscript/actions/runs/47931277374), job 147020043269, successful clean Lean 4.36.0 build (10 jobs) and defining-module audit. First attempt a1efed53aba3b1127137c62b4456aa9fb5c9c594 failed in run 47930964679 due to one missing explicit Unit witness in decoded_relation_unique; supplied the witness without changing the proposition. Final implementation additionally demonstrates SupportedPass on a separately supplied table/certificate and PassAvailable for the explicitly selected canonical candidate. No build warning in final Translation log. The audit reports 112 named Translation declarations, 30 Foundation and 11 Example, namespace sweep 265/30/389 respectively (overlapping imports, not unique total). Only empty dependencies and standard propext observed; no unauthorized reported dependencies. 64 named Translation theorems total (45 none, 19 propext), 60 added during T2 relative to T1, of which 25 were added during adversarial review (18 none, 7 propext). No Foundation or Example edits.

| New theorem | Actual reported axioms |
|---|---|
| supported_pass_comp | propext |
| support_has_target | none |
| available_comp | none |
| empty_coverage_vacuous | none |
| refusing_pass_vacuous | none |
| empty_target_pass_not_supported | none |
| decoded_relation_unique | none |
| total_realizes_decoded_runs | none |
| broad_relation_not_decodable | none |
| coverage_allows_aliasing | none |
| defined_not_must_return | propext |
| adequate_report_can_invent_runs | none |
| bool_rep_decodes | none |
| table_check_binding | none |
| table_check_complete | propext |
| table_check_iff | propext |
| table_invalid_inputs_error | propext |
| checked_table_decoded_runs | propext |
| table_validated_supported | propext |
| canonical_table_available | none |
| bool_rep_unique | none |
| refinement_can_break_noninterference | none |
| forward_matching_not_refinement | none |
| forward_steps_not_backward | none |
| stuttering_needs_progress | none |

## Strengthening decisions and boundaries

SupportedPass is success-conditional and its target property remains explicitly chosen, not necessarily must-return. For the pure profile choose IsReturn or a stronger return-related property; pair it with sound/adequate execution semantics, output decoding, explicit availability and an inhabited requested domain. PassAvailable may itself be vacuous on empty requested domain. The two-way coverage of ConfigCoverage does not imply injectivity; the concrete BoolRep decoder proves uniqueness, but other encodings may require different premises or a weaker observational contract. Composition uses exactly relational-composite input links, rather than an arbitrary endpoint restriction. The composed relation is not an equivalence theorem. No guarantee that every relation is a faithful semantic representation; DecodesRelation is relative to the supplied decoder and its external specification.

The table checker is complete for its exact finite semantic contract (existence of accepted certificate iff TableGood). The certificate is a source-selector tag, not an independently supplied proof term; candidate entries are checked exhaustively over the two valid inputs. General validation remains incomplete/undecidable as applicable. table_invalid_inputs_error covers every Nat outside the valid Boolean domain; it does not prove parsing or host input safety. checked_table_decoded_runs proves all modeled runs return the source's decoded value under the established one-step model. There is still no general maximal-run construction, semantics adequacy proof for arbitrary target languages, or contextual security result.

N17 now has a checked finite public behavior equality counterexample (not all definitions of noninterference). N18 has explicit finite transition examples: identity forward-step matching permits an additional target terminal branch; an infinite source path matched with zero target steps is compatible with an unrestricted local stutter condition, but not a strict natural rank. No general forward/backward simulation theorem is claimed. The previous N4–N9/N12 counterexamples remain checked. T3 N10/N11 and witness expansion untouched.

| Acceptance gate | Evidence |
|---|---|
| Prior T1 approval | exact commit 3b5323dbf2bf78c80041c5215dddd6e5beb802ca and CI 47927287800 |
| Reassess premises and research | findings above and sources; focused literature recheck only |
| Stronger pass composition and availability | supported_pass_comp, support_has_target, available_comp, table_validated_supported, canonical_table_available |
| Nonvacuity and representation safeguards | empty_coverage_vacuous, refusing_pass_vacuous, empty_target_pass_not_supported, decoded_relation_unique, broad_relation_not_decodable, coverage_allows_aliasing, bool_rep_unique |
| Return values and adequacy | total_realizes_decoded_runs, checked_table_decoded_runs, defined_not_must_return, adequate_report_can_invent_runs |
| Validator completeness and binding | table_check_complete, table_check_iff, table_check_binding, table_invalid_inputs_error |
| Finite counterexamples | N17/N18 proofs listed above, previous N4–N9/N12 retained |
| Exact implementation CI / axiom audit | run 47931277374 success; all theorem inventory above |
| Final documentation-head CI | must be checked at exact current review head before approval |
| Scope preservation | no T3, no production work, main and legacy unchanged to be verified at final head |
| Handoff and PR | update after final evidence; owner approval pending |

No independent kernel or external formalization audit; trusted Lean toolchain and library, CI installer and hosted runner remain assumptions. Actual C/JS/Wasm, source artifacts, operational completeness for real systems, and general semantic witness theory are later work. Do not claim full compiler correctness or proof of architecture optimality.
