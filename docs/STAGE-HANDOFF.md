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
Owner explicitly approved T5a at 63e3883c24335e038bc3adb2e660e01b75ba7be0; exact CI 47949086066 passed; T5b only authorized. Owner explicitly approved T5b at fd28997ef5cb72403c132dfec299c576100a1ed4; exact push CI 47954446257 and PR CI 47954457161 passed. T5c was authorized. Owner explicitly approved T5c at 1596d71126ab371f5d5192ad7a5384a9432c0724; exact push 47980495837 and PR 47980504202 passed. T6 only authorized.

| Stage | State |
|---|---|
| T0–T5c | APPROVED |
| T6 | IN_PROGRESS |
| T7–T8, I1–I5 | NOT_STARTED |

T5b implementation baec2ed69e12314b8a874511bba2d451a9b5599f, [exact CI](https://github.com/dwijayuda/proofscript/actions/runs/47954006835) passed. 48 ES2025 theorems (13 no axioms reported, 5 propext only, 27 propext/Quot.sound, 3 all permitted standard axioms); 252 named theory theorems overall. Independent restricted exact integer Number semantics, constructive binary64 representability, unsigned normalization and Core primitives, Bool/Word/null Unit coverage and decoding, finite execution and host classification. Node v24.22.3 V8 13.6.233.17-node.63 default and --jitless 633 pairs each, C regressions green. Read T5B-RESEARCH.md and T5B-VERIFICATION.md for actual evidence, normative and reuse scope. No full IEEE754 implementation proof, full ECMAScript fidelity theorem, actual JS source translation or wrapper verification. No third-party dependency. Existing Foundation, Translation, Example, Core, C11 and legacy intended unchanged; workflow/audit expanded for new module and probes. Recover exact final head and CI, preservation comparison and PR before requesting approval.

T5c strengthened implementation 9df99e7d0207b8210e4b81c6107181bfa7943875, exact push CI 47980116691 and PR CI 47980122748 passed. 45 new Wasm1 theorems, 297 overall; 19 no reported axioms, 23 propext only, 3 propext/Quot.sound. 18 clean-build jobs, all defining-module audits passed and isolated negative axiom control rejected. Actual Node v24.22.3 V8 13.6.233.17-node.63 default, liftoff-only, no-liftoff each passed 633 pairs; prior C and ES2025 regressions passed. Initial run 47979728918 failed on unsupported Node flag after successful default probe; fixed and verified, strengthened frame/Bool/modulo checks passed. Legacy and main preserved. Read T5C-RESEARCH.md and T5C-VERIFICATION.md for evidence, normative scope and limitations. No actual Core-to-Wasm translation, complete Wasm semantics fidelity, verified parser/encoder or production emitter.

## Next action
T6 only: full portable Core to actual C11/ES2025/Wasm1 AST translations; semantic preservation, nonvacuity, normalized observations, named source correspondence and property transfer; adversarial checks and runtime differential fixtures where applicable. No T7 artifact theorem, production emitter or merge.

T6 structural all-target compiler proof commit ec2a397221b9d9868014fede87a673ee348bb77d passed push CI 47981614019. Initial proof attempts failed due to dependent elaboration; fixed without changing approved theory. Normalized behavior, TotalRealizes, source property and mutant proof candidates at 32a8b83f7676a0c0a74c5caa6f361162bac6f5f6; final proof and new runtime differential fixtures must be checked at exact head. T6-RESEARCH.md records design and primary literature. No approval yet.
