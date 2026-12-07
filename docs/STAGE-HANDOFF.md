# ProofScript regular-chat handoff

Repository: dwijayuda/proofscript
Branch: research/formal-theory
PR: https://github.com/dwijayuda/proofscript/pull/3 (draft; do not merge)
Legacy expected tree: 50298d9793c67156fca6b1521d069d8e2a0097d3
Main baseline: c4a4004f7057905230c239290c43593326825363

## Approval ledger
T0 APPROVED at b72fbebcfaac16c5e8700e121b83978ce938aa72.
T1 APPROVED at 3b5323dbf2bf78c80041c5215dddd6e5beb802ca.
Owner explicitly approved strengthened T2 at 417c41db4c134a7bf99c166b44f3e469c12bc3cc; exact CI 47931630006 passed; T3 only authorized. No T3 approval or T4 authorization.

## Stage ledger
| Stage | State |
|---|---|
| T0–T2 | APPROVED |
| T3 | READY_FOR_APPROVAL subject to successful exact final documentation-head CI |
| T4–T8, I1–I5 | NOT_STARTED |

T3 implementation 12e14d82e702547b4964fc808570598825f4384a exact run https://github.com/dwijayuda/proofscript/actions/runs/47932820294 passed first attempt. 35 additional named theorems (21 no reported axioms, 13 propext only, one propext/Classical.choice/Quot.sound); 39 Example theorems total. Stack safety, continuation preservation, normalized witnesses and singleton theorem, source/target and noncanonical alternative equivalence, canonical checker, N10/N11 counterexamples and boundary fixtures checked. Read T3-RESEARCH.md and T3-VERIFICATION.md for scope, research and actual inventory. No actual Wasm, C, JS, Core or production code. Foundation, Translation, workflow, toolchain, audit and legacy intended unchanged; recover exact current head, CI and tree comparisons before approval request.

## Next action
Stop for T3 approval at actual final reviewed commit and T4-only authorization. T4: audit reusable frameworks/licenses, define minimal typed executable Core, prove actual named Lean definition correspondence, not unrelated generated model. No production frontend or target backends. Follow STAGED-DEVELOPMENT.md, STAGE-PROMPTS.md and FORMAL-THEORY-V0.2.md. Do not merge or proceed automatically.
