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
T4 APPROVED at 2d8fe224c023a64b4a324e99bcbc8201527583c3.
Owner explicitly approved T5a at 63e3883c24335e038bc3adb2e660e01b75ba7be0; exact CI 47949086066 passed; T5b only authorized. Owner explicitly approved T5b at fd28997ef5cb72403c132dfec299c576100a1ed4; exact push CI 47954446257 and PR CI 47954457161 passed. T5c only authorized.

| Stage | State |
|---|---|
| T0–T5b | APPROVED |
| T5c | IN_PROGRESS |
| T6–T8, I1–I5 | NOT_STARTED |

T5b implementation baec2ed69e12314b8a874511bba2d451a9b5599f, [exact CI](https://github.com/dwijayuda/proofscript/actions/runs/47954006835) passed. 48 ES2025 theorems (13 no axioms reported, 5 propext only, 27 propext/Quot.sound, 3 all permitted standard axioms); 252 named theory theorems overall. Independent restricted exact integer Number semantics, constructive binary64 representability, unsigned normalization and Core primitives, Bool/Word/null Unit coverage and decoding, finite execution and host classification. Node v24.22.3 V8 13.6.233.17-node.63 default and --jitless 633 pairs each, C regressions green. Read T5B-RESEARCH.md and T5B-VERIFICATION.md for actual evidence, normative and reuse scope. No full IEEE754 implementation proof, full ECMAScript fidelity theorem, actual JS source translation or wrapper verification. No third-party dependency. Existing Foundation, Translation, Example, Core, C11 and legacy intended unchanged; workflow/audit expanded for new module and probes. Recover exact final head and CI, preservation comparison and PR before requesting approval.

## Next action
T5c only: independent normative scalar Wasm semantics, representation/primitive bridges, typed stack execution, traps and host assumptions, runtime conformance and exact-head CI. No T6, production code or merge. Prior T5b evidence remains in T5B-VERIFICATION.md and PR history.

T5c candidate: ProofScript/Theory/Wasm1.lean, T5C-RESEARCH.md, tests/wasm1/scalar_probe.mjs, audit and CI integration. Verify actual candidate head; no successful build/audit/runtime result claimed yet. Complete gates before requesting T6 approval.
