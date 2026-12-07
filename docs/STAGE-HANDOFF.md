# ProofScript regular-chat handoff

Repository: dwijayuda/proofscript
Branch: research/formal-theory
PR: https://github.com/dwijayuda/proofscript/pull/3 (draft; do not merge)
Legacy expected tree: 50298d9793c67156fca6b1521d069d8e2a0097d3
Main baseline: c4a4004f7057905230c239290c43593326825363

## Approval ledger
T0 APPROVED at b72fbebcfaac16c5e8700e121b83978ce938aa72.
T1 APPROVED at 3b5323dbf2bf78c80041c5215dddd6e5beb802ca.
T2 APPROVED at 417c41db4c134a7bf99c166b44f3e469c12bc3cc.
Owner explicitly approved T3 at a7a9f79eaf71a34f422db79cadd0f6ad638d0096, CI 47933215522 passed; T4 only authorized. No T4 approval or T5 authorization.

| Stage | State |
|---|---|
| T0–T3 | APPROVED |
| T4 | READY_FOR_APPROVAL subject to final exact documentation-head CI |
| T5–T8, I1–I5 | NOT_STARTED |

T4 implementation fe8252a4411edffd904555f1b1daa688bf219449, exact CI https://github.com/dwijayuda/proofscript/actions/runs/47935174275 passed. 31 named Core theorems: 12 no reported axioms, 18 propext only, one propext/Quot.sound. Intrinsic scalar Core, evaluator and separate relation, sound/complete/total/deterministic, modular primitives, actual five named Lean source correspondences, concrete proof erasure, dependency inventory, mutation/type exclusions, isolated negative axiom audit. See T4-RESEARCH.md and T4-VERIFICATION.md. No external dependency, no actual target models, no production frontend. Preserve Foundation, Translation, Example, legacy and main; import and audit script expanded to check Core. Recover exact final review SHA, CI and tree preservation before requesting owner approval.

## Next action
Stop at T4 approval checkpoint; no merge. If approved, authorize T5a only — faithful restricted C semantics, normative C version/representation/definedness and primitive proofs. T5b JS and T5c Wasm each require separate approval; all three before T6. Audit Trust-Lean MicroC theorem/grammar and licensing before reuse, consider CompCert; no unsupported guarantee or automatic adoption. Follow STAGED-DEVELOPMENT.md and STAGE-PROMPTS.md.
