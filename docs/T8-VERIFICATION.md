# T8 verification and closeout evidence

Owner approved T7 at 38557effbadf350566e449c087041377fff7e78c (push 47985218035 and PR 47985223423 success). T8 only. This report records actual implementation checks; final exact review-head CI and preservation must be confirmed before T8 owner approval. No I1, merge or production work.

## Actual checks and failures

- 7c77c20b5a12a16075cdfe754a3b34dc51ac18bc records owner approval.
- 691090ef8a642259c32e87cd2e27e0e06f5e0d5a initial T8 independent decoder candidate failed push 47986579032: literal export section size was 9 instead of 10; signedFive guard simplification and false Bool branch proof. This is a real error in the new independent decoder candidate, not an approved T7 encoder error. Corrected using normative framing and exact proof simplification, no prior theorem modified.
- 36aeec26cd0a56644e779f62fda9f20b9e59eeae added hardened replay and independent Python decoder tests. Corrected proof head fb92316a09311cdeb90b4549fec2c9db3c056d50 [exact push 47986855665](https://github.com/dwijayuda/proofscript/actions/runs/47986855665) job 147209309882 passed; actual logs inspected. Lean 4.36.0 clean build 24 jobs, fresh stored proof recheck using bundled leanchecker --fresh ProofScript (same reference kernel), all ten defining-module audits and unauthorized-axiom negative control passed. Previous T5/T6 and T7 tests retained. Clean standalone replay twice, 18 exact artifacts, 18 canonical grammar + semantic proofs plus independent_inc_bytes on literal actual Wasm file; all 19 prior mutations rejected; 39,879 actual emitted-file runtime comparisons across nine modes; independent Python interpreter 593 pairs / 4,151 results from actual six emitted Wasm modules, six malformed modules rejected and valid wrong opcode has distinct result. Four host-adapter negative checks passed in this initial complete run. Artifact uploaded ID 16136255146.
- 0093710ca11f4473c11a18830f793a8f6a42e62e adds actual code-size measurement for seven doubling depths, rejects absolute path in addition to previous four adapter checks. Exact push 47987196119 / PR 47987204363 scheduled by GitHub; final review-head CI must verify both additions. No empirical growth numbers asserted before logs. 
- cbd1b51cdf140e0b7aedd903ed0ce7cb3cd3770b is supported-profile and audit report documentation commit. Further documentation-only closeout review head must pass entire workflow. The PR description records final run IDs after completed status; no self-referential commit hash required.

## New theorem audit (actual output at fb92316a)

15 named Closeout theorems: one with no reported axioms, eight propext only, two propext/Quot.sound, four propext/Classical.choice/Quot.sound. 395 named theory theorems overall, 23 named Closeout declarations printed, 2407 namespace declarations in Closeout defining-module sweep including imported/generated declarations, not 2407 new proofs. All ten defining-module audits passed. inc_independent_bytes replay theorem reports the three permitted standard axioms. No unauthorized axioms detected. Counts and proof recheck do not verify the informal statement/model's adequacy or prove absence of bugs in the same kernel.

| Theorem | Reported axioms |
|---|---|
| signedFive_roundtrip | propext, Classical.choice, Quot.sound |
| independent_inc_decode | propext |
| independent_inc_bytes | propext, Classical.choice, Quot.sound |
| independent_wrong_opcode | propext |
| independent_wrong_result | propext, Quot.sound |
| independent_wrong_rejected | propext |
| independent_malformed_signed | propext |
| independent_trailing_rejected | propext |
| different_ast_same_bytes | none |
| different_ast_same_behavior | propext |
| c_bytes_not_source_type_identity | propext |
| arbitrary_parser_can_disagree | propext |
| generic_artifact_contract | propext, Classical.choice, Quot.sound |
| generic_wasm_parser_conditional | propext, Classical.choice, Quot.sound |
| native_behavior_unconstrained | propext, Quot.sound |

## Acceptance review

| Requirement | Evidence and disposition |
|---|---|
| All T0–T7 exact approvals independently recovered | T8-CLOSEOUT ledger incl historical T0 failure, T1 fix |
| Audit statements, semantics, dependencies and actual evidence | T8-CLOSEOUT per-layer review, preserved nine prior theory modules, fresh recheck, axiom audit, actual artifact replay |
| Actively challenge assumptions and repair demonstrated weaknesses | Closeout.lean counterexamples, strict narrow byte-only interpreter proof, generic conditional parser theorem, host replay hardening, independent byte-driven empirical interpreter |
| Research reuse/scalability/practical value | T8-CLOSEOUT architecture comparison incl Peregrine, Trust-Lean, VeIR; growth measurement and hard refusal/sharing requirement |
| Freeze actual supported profile and claim matrix | SUPPORTED-PROFILE.md; C/JS conditional parser, restricted Wasm grammar, independent narrow theorem, native assumptions explicit |
| Reproducibility | SUPPORTED-PROFILE commands, full trusted history/revision, fresh clean build/replay; actual published evidence bundles |
| No unresolved blockers to narrow modeled theory | Conditional on final exact CI; explicit open blockers to unrestricted production/native correctness |
| Exact-head CI and baseline protection | Final push and PR success must be checked; main/legacy and prior theory/toolchain/tests preservation mandatory |
| Owner approval | Pending T8 exact reviewed SHA and separate I1 authorization |

No theory gate is silently weakened. T8 recommendation is conditional GO for a narrow, separately authorized I1 experimental pilot, not general production readiness. No new production source extraction, CLI, backend or optimizer. Prior nine Lean theory modules must remain byte-identical; only replay/harness scripts, CI/audit and new independent review module/tests intentionally changed.
