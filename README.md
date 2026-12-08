# ProofScript

Lean-native research prototype for portable software with explicit mathematical evidence.

## Current status

T0–T8 and I1a–I1c approved. I1d.1 practical scalar pilot passed on prior exact-head baseline; latest exact-head review pending. I1d.2 comparative agent evaluation DEFERRED (0/54), not a blocking implementation dependency. I2 planning and research only, [proposed roadmap](docs/I2-RESEARCH-ROADMAP.md); no I2 implementation or merge authorized. Existing [PS-Scalar-0.1 profile](docs/SUPPORTED-PROFILE.md) and legacy archive preserved. See [active stage handoff](docs/STAGE-HANDOFF.md).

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
