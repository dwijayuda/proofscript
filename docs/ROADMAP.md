# Application-driven ProofScript roadmap (owner-approved revision)

T0–T8 frozen at 4f4be783f06db4c74daa8e1506743088fd716e50. I1a only authorized. Full gate definitions: STAGED-DEVELOPMENT.md. Earlier target-first roadmap superseded.

| Stage | Deliverable | Exit gate |
|---|---|---|
| I1a | Comparative feasibility and reuse | Reproducible experiment source/logs, matched workload, per-tool scope/compatibility/licensing, blocked cases honestly recorded, reasoned reuse decision, measurable downstream gates. An unavailable tool is not a successful benchmark; if material uncertainty prevents decision, mark BLOCKED. |
| I1b | Proof-producing admission | At least 12 unseen scalar declarations covering every Core constructor and 12 negative cases, including wrong argument order, shadowing, helper substitution, unsupported operations and malicious proof assumptions. Exact named theorem, dependency closure, nonempty input coverage; independently recheck proofs. Preserve T0–T8. |
| I1c | Scalable artifacts and independent replay | All I1b positives on three targets, exact observed bytes and source proof replay; all prior 19 mutations plus source substitution, proof replacement, stale build, path and budget refusal tests. Enforce documented deterministic pre-expansion limits; growth tower must terminate/refuse under budget. Independent oracle tests at least 633 pairs where applicable; pinned exact-head CI and reproducible CLI user guide. |
| I1d | Practical scalar pilot and agent evaluation | At least 3 useful rules with domain proofs, actual integration in C/JS/Wasm, 30 held-out matched tasks with 3 repetitions per available system or owner-approved documented reduced protocol before measurement, report proof validity, task success, tokens, elapsed time, repair attempts, size and negative results. Owner go/no-go; no scope widening. |
| I2 | Useful verified computation | Each subgate specifies semantics, actual useful workload, source/target/ABI preservation, exact artifacts, adversarial tests, resource bounds and CI. At least one useful verified library; no automatic target proliferation. |
| I3 | Demand-driven ecosystem interoperability | At least two concrete host integrations with explicit ABI/admission and source/target evidence; each new native backend has separate normative model and certificate gate. Report native conditional vs modeled guarantees. |
| I4 | Stateful components and systems | Each extension has independently stated domain invariant, operational/trace model, applicable simulation/definedness/liveness, concrete use case, host contracts, tests and CI; no automatic whole-app proof. |
| I5 | Optional verified infrastructure and bootstrap | Reproducible seed/successor with explicit TCB and semantic evidence if selected, or justified reuse/no-go decision. Binary equality alone is not correctness. No automatic merge. |

Functional correctness and translation correctness are distinct; both required for useful components. Direct source and Wasm are complementary. Self-hosting optional; no new proof kernel/parser. Preserve legacy and all approved theory.
