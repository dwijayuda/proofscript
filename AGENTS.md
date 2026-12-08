# Development instructions

Current phase: documentation-only research (D0). Read README.md, docs/OPTION-B.md, PREIMPLEMENTATION-REVIEW.md, TRANSPILER-FIRST.md, PORTABLE-CORE.md, TARGET-MATRIX.md, ASSURANCE.md and EXPERIMENTS.md before changes. Do not start implementation, package setup, toolchain setup or CI until explicitly authorized. Option B is the adopted direction; transpiler-first is a recommended experiment, not a proven architecture. Keep full Lean for proofs; use a restricted executable core and checked lowering. Reuse Lean elaboration; do not introduce an independent proof kernel, parser or package manager without reviewed justification. After approval, follow E1 onward and resolve .ps/.lean workflow and shared scalar semantics before adding target features. Aim for a small multi-target slice, with Lean/C prioritized for assurance. Fail closed for unsupported features. Never claim formal guarantees beyond actual theorem, artifact and assumptions. No sorry or unauthorized axioms in assured proofs. Maintain negative tests, reproducible evidence, and clear trust boundaries. Keep legacy/ immutable unless the owner explicitly requests an archival correction; review any donor code independently. Update design docs and stage gates as evidence accumulates. Do not treat historical reports as active verification. No root npm commands or legacy workflows for the new project.


Semantic architecture review: also read docs/SEMANTIC-ARCHITECTURE.md, WASM-EQUIVALENCE-RESEARCH.md, EQUIVALENCE-CALCULUS.md and SEMANTIC-RESEARCH-GATES.md. Do not treat identical WASM binaries as source equivalence without justified source bridges. Evaluate direct verified emitter, independent reification and WASM witness on equal scope after approval. Do not implement now.


Latest recommended baseline (pending owner review): read docs/ARCHITECTURE-DECISION.md, PROOF-PIPELINE.md, ARCHITECTURE-EVIDENCE-REVIEW.md and ARCHITECTURE-ACCEPTANCE.md before design work. Prefer reuse-first proof-producing extraction, compositional certified canonical emitters and exact target bytes evidence; use reverse reification/SAT selectively. Do not add a second IR or require WASM without demonstrated need. D0 only; no implementation.


Owner has authorized theory research and initial Lean formalization only. On research/formal-theory, read docs/FORMAL-THEORY.md, FORMAL-THEORY-LITERATURE.md and THEORY-GATES.md. The earlier D0 prohibition remains for production compiler, actual target backends and runtime; it does not prohibit this small theory package and its CI. Do not claim machine-checked results before exact-head build success. Do not merge without review.


T0 review executed; status READY_FOR_APPROVAL, owner approval pending. Read docs/T0-REVIEW.md, FORMAL-THEORY-V0.2.md, T0-THEOREM-INVENTORY.md, STAGED-DEVELOPMENT.md and STAGE-HANDOFF.md. v0.2 is the proposed reviewed specification. Do not repair CI or change Lean code until explicit T0 approval and T1 authorization. No merge. Exact-head CI failed before build at reviewed parent; no proof or axiom claims.


Owner approved T0 at b72fbebcfaac16c5e8700e121b83978ce938aa72 and authorized T1 only. T1 implementation CI passed at 1e06d81c8f07ca22fded1f8b348632d7d4b1346a. Read docs/T1-VERIFICATION.md and docs/STAGE-HANDOFF.md; these supersede earlier pending T0 status. Check final exact PR head CI and request T1 approval; do not start T2 or merge.


T1 owner approved at 3b5323dbf2bf78c80041c5215dddd6e5beb802ca; T2 only authorized and implementation CI passed at 25eae0bcdd16d45d99bda8e724dc73ed47375cc7. Read T2-VERIFICATION.md, T2-RESEARCH.md and STAGE-HANDOFF.md; supersede earlier pending T1 status. Check exact final head CI, stop for T2 approval and do not start T3 or merge.


Latest owner instruction: further review and strengthen T2 only. See docs/T2-ADVERSARIAL-REVIEW.md and STAGE-HANDOFF.md. Implementation cd5d426ca6112060c1f4691aadff1b1ba88ff88d passed CI 47931277374. Check final review head and request T2 approval only. Do not begin T3 or merge.


Owner approved strengthened T2 at 417c41db4c134a7bf99c166b44f3e469c12bc3cc and authorized T3 only. T3 implementation CI passed at 12e14d82e702547b4964fc808570598825f4384a. See docs/T3-RESEARCH.md, T3-VERIFICATION.md and STAGE-HANDOFF.md for latest state superseding earlier T2 instructions. Check final exact-head CI; stop for T3 approval. No T4, production work or merge.


Owner approved T3 at a7a9f79eaf71a34f422db79cadd0f6ad638d0096 and authorized T4 only. T4 implementation CI passed at fe8252a4411edffd904555f1b1daa688bf219449. Read docs/T4-RESEARCH.md, T4-VERIFICATION.md and STAGE-HANDOFF.md; supersedes earlier pending T3 notes. Final exact-head CI and T4 approval required. No T5a or other target work, no production implementation or merge. If later authorized, T5a/T5b/T5c have separate gates.


Owner approved T4 at 2d8fe224c023a64b4a324e99bcbc8201527583c3 and authorized T5a only. T5a implementation CI passed at c281a1c13ef9dab9a6759b96328a25f34accb935. Read docs/T5A-RESEARCH.md, T5A-VERIFICATION.md and STAGE-HANDOFF.md; supersedes earlier pending T4 notes. Check final exact-head CI, request T5a approval. No T5b, T5c, T6, production work or merge.


Owner approved T5a at 63e3883c24335e038bc3adb2e660e01b75ba7be0 and authorized T5b only. T5b implementation CI passed at baec2ed69e12314b8a874511bba2d451a9b5599f. Read docs/T5B-RESEARCH.md, T5B-VERIFICATION.md and STAGE-HANDOFF.md; supersedes earlier pending T5a instructions. Check final exact-head CI and stop for T5b approval. No T5c, T6, production work or merge.


Owner approved T5b at fd28997ef5cb72403c132dfec299c576100a1ed4 and authorized T5c only. Read docs/T5C-RESEARCH.md and STAGE-HANDOFF.md. T5c is IN_PROGRESS until exact-head CI, audit and preservation evidence; no T6, production work or merge.


T5c strengthened implementation CI passed at 9df99e7d0207b8210e4b81c6107181bfa7943875, push 47980116691 and PR 47980122748. See docs/T5C-VERIFICATION.md and STAGE-HANDOFF.md. Check final review-head CI and stop for explicit T5c approval. No T6 or production work or merge.


Owner approved T5c at 1596d71126ab371f5d5192ad7a5384a9432c0724 and authorized T6 only. T6 is IN_PROGRESS. No T7, production work or merge. See STAGE-HANDOFF.md.


T6 full implementation and tests passed at 3ff749752c86fe68ad33616f3898fe1f50f0ed07, push 47982098483 and PR 47982103882. Read docs/T6-RESEARCH.md, T6-VERIFICATION.md and STAGE-HANDOFF.md. Check final exact review-head CI and stop for T6 approval. No T7, production work or merge.

Owner approved T6 at 9f5967e956d186d39732c4e97c53f59f6d078ca3 and authorized T7 only. No T8, production work or merge. See STAGE-HANDOFF.md.


T7 first complete artifact exact push 47984134459 and strengthened PR 47984398626 succeeded; see docs/T7-RESEARCH.md, T7-VERIFICATION.md and STAGE-HANDOFF.md. Check final exact review-head push/PR CI and stop for T7 approval. No T8, production work or merge.

Owner approved T7 at 38557effbadf350566e449c087041377fff7e78c and authorized T8 only. No I1 production implementation or merge. See STAGE-HANDOFF.md.


T8 initial implementation fb92316a09311cdeb90b4549fec2c9db3c056d50 passed exact push 47986855665. Read T8-CLOSEOUT.md, T8-VERIFICATION.md, SUPPORTED-PROFILE.md and STAGE-HANDOFF.md; final reviewed-head CI required. Stop for explicit T8 approval and separate I1 authorization. No production changes or merge.


Latest owner instruction supersedes earlier I1 roadmap: T8 APPROVED at 4f4be783f06db4c74daa8e1506743088fd716e50; revised roadmap approved; I1a only authorized on research/i1a-feasibility. Isolated feasibility experiments permitted, production admission/CLI/backend changes and dependency adoption prohibited. No merge, I1b or wider scope. Read revised STAGED-DEVELOPMENT.md, ROADMAP.md, STAGE-PROMPTS.md, STAGE-HANDOFF.md.

I1a experimental code head dad492e50caec0b40d593e01e60094f9bb517a24 passed exact push 47995484542 and PR 47995493531 (bounded external blockers explicit). See docs/I1A-COMPARATIVE-FEASIBILITY.md. Final documentation-only tree comparison required, then stop for explicit I1a approval and I1b only. No dependency adoption, production changes or merge.

Owner approved I1a at 0cbf1ab6a35ff9ea62b34cdadf4bf07ab6d2c14b and authorized I1b only on feature/i1b-admission. Keep approved theory, planning experiment code, toolchain and legacy unchanged. No I1c or merge.

I1b first complete candidate fc936cb876b308b175ae2b9c92c03a3cc57254e6 passed exact push 48010379929 and PR 48010386982. Read docs/I1B-ADMISSION.md, STAGE-HANDOFF.md. Hardened candidate and final exact review-head CI must be checked; stop for explicit I1b approval. No I1c or merge.

I1b hardened executable head 7a4e603be333f933a059ab989f29c678733cc841 passed exact push 48010755694 and PR 48010765829, 16 admissions, 23 refusals, 32 checked certificates, 11/11 constructors, independent review and fresh kernel replay. Final documentation-only exact CI mandatory before approval. Stop for I1b approval and I1c only; no merge.


Owner explicitly approved I1b at 67b6a706db89c943f5dc05c614df29a0b55fe84c and authorized I1c only. Separate feature/i1c-artifact-replay, draft PR #6 against exact approved I1b. Read docs/I1C-ARTIFACT-REPLAY.md and STAGE-HANDOFF.md. Additive guarded canonical artifact generation and independent replay candidate; I1c IN_PROGRESS, exact final push/PR CI and all runtime/mutation gates required. No merge, profile widening, external dependencies, I1d or later stages.


Owner explicitly approved I1c at c15736dd9104c73c9a6f7e1e05a1e0177fd1edfb; I1d only authorized on feature/i1d-scalar-pilot. Read docs/I1D-SCALAR-PILOT.md and STAGE-HANDOFF.md. Preserve all previous executable code/tests. Do not merge, adopt dependencies, widen PS-Scalar-0.1 or start I2. Full matched agent evaluation required; no fabricated or reduced results without owner approval.


Active owner-approved I1d reduced exploratory protocol (2026-12-08): 9 named held-out tasks x 2 repetitions x 3 original arms = 54 actual trials. Supersedes prior full-run count, not any proof/runtime/telemetry/isolation gate. Read active amendment and handoff. No actual trials yet; no I2, merge, dependency adoption, live API spending or fabricated results.


## Active owner-authorized roadmap amendment — 2026-12-08

The owner explicitly authorized: split I1d into I1d.1 Practical Scalar Pilot and I1d.2 Comparative Agent Evaluation; verify latest technical head and exact-head CI before I1d.1 approval; defer I1d.2 without waiver and remove its blocking dependency; authorize I2 planning/research only; request explicit approval of revised I2 roadmap before implementation. No merge, external dependency adoption, new profile implementation, or fabricated results authorized.

- I1d.1: IN_PROGRESS pending latest exact-head review. Prior successful complete technical candidate 767b2bb61527e217104e94fbd6a3db5d8ee116ca (push 48072555688, PR 48072564749, both SUCCESS; actual PR pilot log 147498993046 inspected). Latest I1d branch head 3b8b537ef7de99485eb0077d29e466c507540536 exact push 48080093921 and PR 48080109285 pending at review; do not approve before actual success/independent audit. Owner approval must name exact reviewed commit. Preserve the earlier technically verified baseline.
- I1d.2: DEFERRED, not PASSED or APPROVED; 0/54 actual trials. Freeze the existing 30-task bank, selected nine tasks, matched three arms/two repetitions, source/proof/oracle requirements, per-trial budgets, exact records and all negative evidence. Keep preflight implementation and pending alternative subscription protocol amendment as research only, not approved replacement. Resume at frozen experimental revision, or explicit owner-approved pre-measurement amendment, not against silently expanded I2 compiler. No new live model calls/spending, no synthetic evidence. Original I1d experiment remains an outstanding research deliverable; it is not a predecessor for I2 or later implementation.
- I2 planning: IN_PROGRESS for planning/research ONLY; no executable changes. I2a–I2f and their substages NOT_STARTED. I2 implementation requires I1d.1 APPROVED at exact reviewed head and separate explicit owner approval of revised roadmap and first named substage. I1d.2 is the only dependency exception; every implementation subgate remains separately gated. Later I3–I5 remain NOT_STARTED.
- Separate stacked planning branch research/i2-verified-computation from recorded I1d head; PR against feature/i1d-scalar-pilot. No change to I1d branch or approved implementation, and no merge. I1d branch exact-head CI continues separately. Documentation-only review is not new technical proof. Recover actual head and CI rather than assuming these recorded states are current.

Active I2 proposal: [I2-RESEARCH-ROADMAP.md](docs/I2-RESEARCH-ROADMAP.md). Supersedes historical I1d blocking instructions only as stated above.


## Owner approval of I2 roadmap — 2026-12-08

Owner replied “ok i approve” to the explicit request to approve the proposed I2 roadmap at 4d6dbbe5b0c45acbe95d805b234081c9b7dded6f. Record roadmap/design APPROVED at that exact revision (including proposed dependency order and separately gated scope). This is not approval of I1d.1 or authorization to start I2a: the immediately preceding request expressly held implementation pending I1d.1 independent exact-head review and explicit approval. I1d.2 remains DEFERRED, 0/54, no waiver or protocol change. I1d.1 head 3b8b537ef7de99485eb0077d29e466c507540536: push 48080093921 pending; PR 48080109285 running, subscription runner/containment preflight step passed, full technical gates not yet complete at inspection. Stop before I2 implementation; recover actual I1d.1 head and both CI outcomes, audit logs and preserved prerequisites, then request explicit owner approval of I1d.1 at its verified SHA and authorization of I2a only under the approved roadmap. No merge or dependency adoption. This is a documentation-only approval record, not a new technical proof.


## Owner approved I1d.1 and I2a only

Owner explicitly approved I1d.1 at 3b8b537ef7de99485eb0077d29e466c507540536 and authorized I2a only. I2 roadmap approved at 4d6dbbe5b0c45acbe95d805b234081c9b7dded6f (approval record 767431edd521fe2af36bf236171abbf3dd8a0860). Prior exact-head I1d.1 CI push 48080093921 / PR 48080109285 SUCCESS. I1d.2 DEFERRED, 0/54 and frozen. Work on separate branch feature/i2a-sharing, read docs/I2A-SHARING.md. Preserve all previous executable code, no profile widening beyond sharing, no external dependencies, merge, I2b or agent trials. I2a IN_PROGRESS until all approved roadmap acceptance gates and exact-head CI pass, then request owner approval.
