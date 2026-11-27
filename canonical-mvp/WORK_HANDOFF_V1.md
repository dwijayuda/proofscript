# ProofScript Work handoff: canonical MVP v0.4 → v1.0

Requested outcome: continue implementation through v1.0 in ChatGPT Work, with real commits, checked proofs, runnable generated examples and an honest scoped release. Do not simply write a plan or rename an unfinished prototype v1.0.

## Baseline
Repository: https://github.com/dwijayuda/proofscript
Branch: research/canonical-lean-wasm-mvp (preserve main and legacy PSC).
Last tested implementation: 1825a564f405af4f912ca0d61c642bbaabd83afa
Passing CI: https://github.com/dwijayuda/proofscript/actions/runs/46061440341
Architecture: docs/CANONICAL_LEAN_WASM_ARCHITECTURE.md
Workspace: canonical-mvp/ (Lake, Lean 4.19.0 pinned). Verify actual current HEAD and CI before changing anything; preserve concurrent changes.
Read Canonical.lean, Canonical/{Grammar,Semantics,Binary,MoreTargets}.lean, Main.lean, tests/, examples/generated/ and the CI workflow. v0.4 supports two UInt32 inputs, literals, modular addition and multiplication across Lean, Rust, Python, JavaScript, TypeScript, PHP (64-bit), C11, Go and Lua (64-bit). Three examples, 27 source snapshots, 30 canonical Wasm binaries, 150 binary execution checks. 20 theorem declarations audited in CI; arithmetic models and instruction-byte round trips are proved, not complete language or runtime correspondence.

## Implementation sequence (adjust only with a documented reason)
- v0.5: typed Booleans, equality, unsigned comparison, conditionals; preserve short-circuit/evaluation rules. Add type checking, branch semantics, Wasm structured-control decoder/lowering, general preservation proofs, and examples/tests across supported adapters. Reject ill-typed programs.
- v0.6: local variables, lexical scope, multiple functions, arity/type checking, call graph; prove substitution/environment and lowering correspondence. Explicitly restrict recursion if termination not established. Maintain deterministic ABI, function indices and exports.
- v0.7: bounded arrays/loops and verified algorithms. Specify memory layout, bounds, traps and fuel/termination; prove preservation in supported fragment. Add useful examples (search, aggregation, bounded sorting, policy/financial checks). Do not claim arbitrary memory or effects.
- v0.8: actual extraction from elaborated Lean definitions in an explicit executable fragment; not just generation of .lean source. Prove relation to computational definitions, reject unsupported opaque dependencies, axioms, noncomputable operations and unproved extraction. Use upstream Lean elaboration and kernel; audit LeanExe, Talos and other reusable formal semantics where useful. Do not rebuild Lean.
- v0.9: deterministic artifact-bound certificates: source/spec/environment hashes, target/ABI/profile, proof dependencies, exact supported semantics, reference/candidate bytes, tool versions, explicit assumptions and validation outcomes. Recompute from actual source, never trust sidecars; verify hashes, reject tampering. Add compatible/performance profiles separately, with explicit deviations; no false automatic upgrade to certified.
- v1.0: close release-scope soundness gaps: source text lexer/printer and parser completeness for supported domain, semantic bridge from each claimed certified target subset to independent specification, extraction correctness, complete byte encoder/decoder framing and execution preservation against a clearly identified mechanized Wasm semantics. If official semantics or native runtime correspondence cannot be proved, narrow certified scope and mark other outputs model-verified/compatible; if the minimum end-to-end proof cannot be completed, report blockers and retain prerelease status. Native compiler correctness is a separate assumption. Document release scope precisely, do not call entire languages verified.

## Non-negotiable acceptance gates
1. Keep compiler, parser, semantics, proof checker and canonical Wasm encoding primarily in Lean. External compilers may be used for native empirical testing, not to generate canonical witnesses. One shared IR/backend; language-specific restricted adapters.
2. Parse actual generated source. Prove accepted source binding and semantic preservation independently of code generation. Round-trip or byte identity alone is not a semantic proof.
3. At every milestone run Lean build and real CI. Inspect proof axiom dependencies; reject sorryAx, sorry/admit and unapproved axioms; ordinary Lean axioms may be declared. Keep precise proof statements and explicit denominators. No proof-by-testing.
4. Generate and commit example .ps, readable target sources, actual .wasm binaries, WAT/hex or disassembly when available, comparison reports and reproducible generation scripts in examples/generated/. CI must independently regenerate and compare committed bytes. Include representative boundary, negative and randomized runtime tests. Add GitHub Actions artifacts for larger outputs if needed.
5. Run native target tests and a real Wasm engine separately from the Lean modeled interpreter. Test malformed source/module, mismatches, overflow, traps, invalid types, unsupported constructs and tampered proof manifests. Never conflate model correspondence with full runtime guarantees.
6. Incremental commits and CI fixes, update evidence ledger and roadmap at each milestone. Avoid destructive changes to main or unrelated code. No merge/release publication without meeting the stated release criteria and appropriate user authorization.
7. Final report: links to branch, exact commits, CI runs, generated examples, release notes, proof audit, remaining limitations and supported feature/target matrix. Distinguish checked proofs, tests, assumptions and open obligations.

Work autonomously through the sequence, iterating on failures and recording actual results. Prioritize correctness over version labels. If blocked by tools, permissions or a genuine research gap, record precisely what was attempted and leave a reproducible next step rather than claiming success.
