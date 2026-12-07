# ProofScript regular-chat handoff

Repository: dwijayuda/proofscript
Branch: research/formal-theory
PR: https://github.com/dwijayuda/proofscript/pull/3 (draft, do not merge)
Legacy expected tree: 50298d9793c67156fca6b1521d069d8e2a0097d3
Main baseline: c4a4004f7057905230c239290c43593326825363

## Approval ledger
T0 APPROVED at b72fbebcfaac16c5e8700e121b83978ce938aa72.
T1 APPROVED at 3b5323dbf2bf78c80041c5215dddd6e5beb802ca.
T2 APPROVED at 417c41db4c134a7bf99c166b44f3e469c12bc3cc.
T3 APPROVED at a7a9f79eaf71a34f422db79cadd0f6ad638d0096.
Owner explicitly approved T4 at 2d8fe224c023a64b4a324e99bcbc8201527583c3; exact CI 47935619691 passed; T5a only authorized. No T5a approval or T5b authorization.

| Stage | State |
|---|---|
| T0–T4 | APPROVED |
| T5a | READY_FOR_APPROVAL subject to successful final exact review-head CI |
| T5b, T5c, T6–T8, I1–I5 | NOT_STARTED |

T5a implementation c281a1c13ef9dab9a6759b96328a25f34accb935, [exact run](https://github.com/dwijayuda/proofscript/actions/runs/47948653423) passed. 49 C11 theorems (28 none reported, 13 propext only, 8 propext/Quot.sound); 204 named theory theorems overall. Independent restricted typed C11 scalar semantics, exact ABI, promotions/casts/unsigned primitives, word/Bool/Unit value relations, finite body totality and determinism, negative and boundary fixtures, GCC 15.2 and Clang 21.1.8 at O0/O2 593 pairs each with UBSan. Read T5A-RESEARCH.md and T5A-VERIFICATION.md. No full C semantics, actual artifact correctness or compiler translation; no third-party dependency. Existing Foundation, Translation, Example, Core and legacy intended unchanged; workflow/audit expanded for new module and probes. Recover exact final head CI and preservation evidence before requesting T5a approval.

## Next action
Stop for explicit owner approval at exact final head; authorize T5b only (ECMAScript/JavaScript scalar semantics). Research normative Number exactness, ToUint32/coercion, operand/result types, safe admitted grammar, independent model, primitive/value bridge, adversarial boundaries and actual runtime conformance. T5c separately gated. No T6, production work or merge until appropriate approvals.
