# ProofScript

Lean-native research prototype for portable software with explicit mathematical evidence.

## Current status

T0–T8 and I1a approved; I1b experimental proof-producing admission in review. Revised application-driven [roadmap](docs/ROADMAP.md) approved. I1b only authorized; no I1c CLI, artifact packaging or broader production work. See [I1b admission](docs/I1B-ADMISSION.md). No production CLI, general automatic extraction or merge authorization. See [I1a comparative report](docs/I1A-COMPARATIVE-FEASIBILITY.md). The previous implementation is preserved in [legacy/](legacy/). The supported profile and exact assurance labels are frozen for review in [SUPPORTED-PROFILE.md](docs/SUPPORTED-PROFILE.md), with the independent [T8 closeout review](docs/T8-CLOSEOUT.md), [verification](docs/T8-VERIFICATION.md) and [stage handoff](docs/STAGE-HANDOFF.md).

- Pure typed Bool/U32/Unit Core, eleven constructors, finite deterministic mathematical behavior.
- Machine-checked translations to restricted C11, ECMAScript 2025 and Wasm Core 1.0 ASTs, with normalized observation agreement.
- Canonical .c/.mjs/.wasm printers/encoder, exact artifact/manifest checks and checked grammar derivations, six named source functions and 18 actual artifact paths.
- Independent replay reads exact observed bytes and reconstructs proof; narrow independent Wasm byte interpreter for increment. C/JS normative external parsing conditional; general Wasm decoding/native engine proof not established.
- Actual runtime tests, negative mutations, clean builds, axiom audits and fresh kernel recheck on pinned Lean 4.36.0; no external Lake dependencies.

ProofScript is not a general verified native compiler, not a replacement proof kernel, and not a guarantee about arbitrary Lean code, software specification correctness, external native compilers/host runtimes or execution resources. Read the claim matrix before interpreting proof/test counts.

## Reproduce and inspect

Use a trusted exact reviewed Git checkout with full history. See [supported-profile reproduction instructions](docs/SUPPORTED-PROFILE.md) and [T7 artifact verification](docs/T7-VERIFICATION.md). The theory modules are in [ProofScript/Theory](ProofScript/Theory); [T8 Closeout.lean](ProofScript/Theory/Closeout.lean) contains independent decoder and counterexample proofs. The proof-side replay is not a production command-line tool. Do not import untrusted proof files or .olean caches.

## Architecture and future stages

[Architecture decision](docs/ARCHITECTURE-DECISION.md), [formal design v0.2](docs/FORMAL-THEORY-V0.2.md), [literature](docs/FORMAL-THEORY-LITERATURE.md), [theory gates](docs/THEORY-GATES.md), [staged protocol](docs/STAGED-DEVELOPMENT.md). The earlier design's broad language targets, agent friendliness, self-hosting and general extraction are research goals only. Reuse study (especially Peregrine, Trust-Lean, VeIR) required before broader implementation. T8 and I1a approved; I1b only, later stages each separately authorized. No automatic merge.
