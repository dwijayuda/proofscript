# ProofScript

Lean-native research prototype for portable software with explicit mathematical evidence.

## Current status

T0–T8 and I1a–I1c approved. I1d.1 practical scalar pilot passed on prior exact-head baseline; latest exact-head review pending. I1d.2 comparative agent evaluation DEFERRED (0/54), not a blocking implementation dependency. I2 roadmap approved, [approved roadmap](docs/I2-RESEARCH-ROADMAP.md); no I2 implementation or merge authorized. Existing [PS-Scalar-0.1 profile](docs/SUPPORTED-PROFILE.md) and legacy archive preserved. See [active stage handoff](docs/STAGE-HANDOFF.md).

- Pure typed Bool/U32/Unit Core, eleven constructors, finite deterministic mathematical behavior.
- Machine-checked translations to restricted C11, ECMAScript 2025 and Wasm Core 1.0 ASTs, with normalized observation agreement.
- Canonical .c/.mjs/.wasm printers/encoder, exact artifact/manifest checks and checked grammar derivations, six named source functions and 18 actual artifact paths.
- Independent replay reads exact observed bytes and reconstructs proof; narrow independent Wasm byte interpreter for increment. C/JS normative external parsing conditional; general Wasm decoding/native engine proof not established.
- Actual runtime tests, negative mutations, clean builds, axiom audits and fresh kernel recheck on pinned Lean 4.36.0; no external Lake dependencies.

ProofScript is not a general verified native compiler, not a replacement proof kernel, and not a guarantee about arbitrary Lean code, software specification correctness, external native compilers/host runtimes or execution resources. Read the claim matrix before interpreting proof/test counts.

## Reproduce and inspect

Use a trusted exact reviewed Git checkout with full history. See [supported-profile reproduction instructions](docs/SUPPORTED-PROFILE.md) and [T7 artifact verification](docs/T7-VERIFICATION.md). The theory modules are in [ProofScript/Theory](ProofScript/Theory); [T8 Closeout.lean](ProofScript/Theory/Closeout.lean) contains independent decoder and counterexample proofs. I1c provides a restricted reviewed-source CLI, not a general-purpose production compiler. Do not import untrusted proof files or .olean caches.

## Architecture and future stages

[Architecture decision](docs/ARCHITECTURE-DECISION.md), [formal design v0.2](docs/FORMAL-THEORY-V0.2.md), [literature](docs/FORMAL-THEORY-LITERATURE.md), [theory gates](docs/THEORY-GATES.md), [staged protocol](docs/STAGED-DEVELOPMENT.md). The earlier design's broad language targets, agent friendliness, self-hosting and general extraction are research goals only. Reuse study (especially Peregrine, Trust-Lean, VeIR) required before broader implementation. T0–T8 and I1a–I1c approved; I2 planning only; later implementation substages each separately authorized. No automatic merge.


## Owner approval of I2 roadmap — 2026-12-08

Owner replied “ok i approve” to the explicit request to approve the proposed I2 roadmap at 4d6dbbe5b0c45acbe95d805b234081c9b7dded6f. Record roadmap/design APPROVED at that exact revision (including proposed dependency order and separately gated scope). This is not approval of I1d.1 or authorization to start I2a: the immediately preceding request expressly held implementation pending I1d.1 independent exact-head review and explicit approval. I1d.2 remains DEFERRED, 0/54, no waiver or protocol change. I1d.1 head 3b8b537ef7de99485eb0077d29e466c507540536: push 48080093921 pending; PR 48080109285 running, subscription runner/containment preflight step passed, full technical gates not yet complete at inspection. Stop before I2 implementation; recover actual I1d.1 head and both CI outcomes, audit logs and preserved prerequisites, then request explicit owner approval of I1d.1 at its verified SHA and authorization of I2a only under the approved roadmap. No merge or dependency adoption. This is a documentation-only approval record, not a new technical proof.


## Owner approved I1d.1 and I2a only

Owner explicitly approved I1d.1 at 3b8b537ef7de99485eb0077d29e466c507540536 and authorized I2a only. I2 roadmap approved at 4d6dbbe5b0c45acbe95d805b234081c9b7dded6f (approval record 767431edd521fe2af36bf236171abbf3dd8a0860). Prior exact-head I1d.1 CI push 48080093921 / PR 48080109285 SUCCESS. I1d.2 DEFERRED, 0/54 and frozen. Work on separate branch feature/i2a-sharing, read docs/I2A-SHARING.md. Preserve all previous executable code, no profile widening beyond sharing, no external dependencies, merge, I2b or agent trials. I2a IN_PROGRESS until all approved roadmap acceptance gates and exact-head CI pass, then request owner approval.
