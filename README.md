# ProofScript

**Lean-native verified software construction — Option B.**

ProofScript is a proposed restricted executable dialect of Lean 4, with full Lean available for specifications and proofs. Its purpose is to enable humans and AI agents to build portable software with explicit, machine-checkable correctness evidence, eventually including foundational software infrastructure.

This is an architectural reset, not a new compiler release. The previous implementation is preserved exactly in [legacy/](legacy/). The new implementation has not started.

## Design documents

- [Option B — architectural decision](docs/OPTION-B.md)
- [Core semantics and verification strategy](docs/CORE-AND-VERIFICATION.md)
- [Development roadmap and acceptance gates](docs/ROADMAP.md)
- [Bootstrapping and self-hosting](docs/BOOTSTRAPPING.md)
- [Research agenda and related work](docs/RESEARCH.md)
- [Legacy migration and integrity](docs/LEGACY-MIGRATION.md)

## First milestone

Define a minimal typed executable core, implement its reference semantics in Lean, then build checked lowering and a small C backend. Reuse Lean and Lake rather than recreating the parser, elaborator, or proof kernel. Prioritize one end-to-end verified example over feature breadth.

The archived npm CLI, PSKernel and historical release/assurance claims do not describe the new design. No new compiler, runtime or proof guarantee is claimed yet.

## License

See [LICENSE](LICENSE), copied unchanged from the preserved snapshot.
