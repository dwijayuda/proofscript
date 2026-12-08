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
Owner explicitly approved T5a at 63e3883c24335e038bc3adb2e660e01b75ba7be0; exact CI 47949086066 passed; T5b only authorized. Owner explicitly approved T5b at fd28997ef5cb72403c132dfec299c576100a1ed4; exact push CI 47954446257 and PR CI 47954457161 passed. T5c was authorized. Owner explicitly approved T5c at 1596d71126ab371f5d5192ad7a5384a9432c0724; exact push 47980495837 and PR 47980504202 passed. T6 was authorized. Owner explicitly approved T6 at 9f5967e956d186d39732c4e97c53f59f6d078ca3; exact push 47982556152 and PR 47982563350 passed. T7 was authorized. Owner explicitly approved T7 at 38557effbadf350566e449c087041377fff7e78c; exact push 47985218035 and PR 47985223423 passed. T8 only authorized.

| Stage | State |
|---|---|
| T0–T7 | APPROVED |
| T8 | IN_PROGRESS |
| I1–I5 | NOT_STARTED |

T5b implementation baec2ed69e12314b8a874511bba2d451a9b5599f, [exact CI](https://github.com/dwijayuda/proofscript/actions/runs/47954006835) passed. 48 ES2025 theorems (13 no axioms reported, 5 propext only, 27 propext/Quot.sound, 3 all permitted standard axioms); 252 named theory theorems overall. Independent restricted exact integer Number semantics, constructive binary64 representability, unsigned normalization and Core primitives, Bool/Word/null Unit coverage and decoding, finite execution and host classification. Node v24.22.3 V8 13.6.233.17-node.63 default and --jitless 633 pairs each, C regressions green. Read T5B-RESEARCH.md and T5B-VERIFICATION.md for actual evidence, normative and reuse scope. No full IEEE754 implementation proof, full ECMAScript fidelity theorem, actual JS source translation or wrapper verification. No third-party dependency. Existing Foundation, Translation, Example, Core, C11 and legacy intended unchanged; workflow/audit expanded for new module and probes. Recover exact final head and CI, preservation comparison and PR before requesting approval.

T5c strengthened implementation 9df99e7d0207b8210e4b81c6107181bfa7943875, exact push CI 47980116691 and PR CI 47980122748 passed. 45 new Wasm1 theorems, 297 overall; 19 no reported axioms, 23 propext only, 3 propext/Quot.sound. 18 clean-build jobs, all defining-module audits passed and isolated negative axiom control rejected. Actual Node v24.22.3 V8 13.6.233.17-node.63 default, liftoff-only, no-liftoff each passed 633 pairs; prior C and ES2025 regressions passed. Initial run 47979728918 failed on unsupported Node flag after successful default probe; fixed and verified, strengthened frame/Bool/modulo checks passed. Legacy and main preserved. Read T5C-RESEARCH.md and T5C-VERIFICATION.md for evidence, normative scope and limitations. No actual Core-to-Wasm translation, complete Wasm semantics fidelity, verified parser/encoder or production emitter.

T6 complete implementation and tests at 3ff749752c86fe68ad33616f3898fe1f50f0ed07, exact push CI 47982098483 and PR CI 47982103882 passed. 46 new Certified theorems, 343 named theory theorems overall; 8 no reported axioms, 11 propext only, 27 propext/Quot.sound. 20 clean-build jobs, all eight defining-module audits and isolated negative axiom control passed. Actual full portable Core to C11/ES2025/Wasm1 AST translation, generalized continuation/stack correctness, all runs/definedness, normalized agreement, canonical input coverage and TotalRealizes, actual sourceUpdate certificate composition/property transfer. T6 differential probes: 633 pairs, 15192 actual translated AST model results + 45576 hand-authored real runtime results = 60768 comparisons passed. Prior probes green. Main, legacy and prior theory/probes/pin preserved. Initial proof elaboration failures repaired without weakened gates. Read T6-RESEARCH.md and T6-VERIFICATION.md. Pure substitution may expand exponentially; resource equivalence, full normative target semantics, verified artifact encoder/parser/printing and native toolchain theorem not claimed.

T7 first complete artifact implementation b565e875f42899103dc200482e293b3a7c2ed4b2 passed exact push 47984134459. Strengthened implementation 0c4d1cd235a27b4fd3508a3dcf080bb16e1ad6b0 passed PR 47984398626 (logs inspected); exact push 47984390223 passed. 37 new Artifact theorems, 380 overall; 11 propext only, 4 propext/Quot.sound, 22 propext/Classical.choice/Quot.sound. All nine audits and negative axiom control passed, 22 clean build jobs. Six named source functions, 18 actual canonical emitted artifact/manifest pairs and independent literal-byte kernel replay with 18 modeled grammar + semantic proofs; inc_exact_property for actual Wasm bytes. 19 mutations rejected (17 kernel, 2 host exact-byte closure/revision checks), 39,879 actual emitted-file runtime results passed across nine configurations. Canonical C/JS modeled grammar membership checked; normative external parser/elaboration conditional. Wasm restricted LEB/opcode/section grammar checked, no full parser uniqueness or engine/native theorem. Exact prior closure, reviewed revision, source identity, flags, ABI and assumptions bound. No production CLI. Read T7-RESEARCH.md and T7-VERIFICATION.md. Main/legacy/prior modules/tests/toolchain preserved.

## Next action
T8 independent closeout only: audit theorem statements and trust boundaries, repair demonstrated weaknesses, freeze profile/claims, independently replay actual evidence, compare architecture and report readiness. No production implementation or merge.

T8 audit candidates: 691090ef8a642259c32e87cd2e27e0e06f5e0d5a failed independent decoder proof build (export payload length and simp); corrected at fb92316a09311cdeb90b4549fec2c9db3c056d50, clean build and fresh kernel check passed on push 47986855665 at observation. Replay hardened, independent parser/test and growth test at 0093710ca11f4473c11a18830f793a8f6a42e62e; full CI required. Read T8-CLOSEOUT.md and SUPPORTED-PROFILE.md. T8 not approved, I1 not authorized.
