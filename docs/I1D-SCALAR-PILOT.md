# I1d — Practical scalar pilot and agent evaluation (pre-registration)

Owner approved I1c at `c15736dd9104c73c9a6f7e1e05a1e0177fd1edfb` and authorized I1d only. Exact push 48046837635 and PR 48046845915 succeeded; final I1c evidence archives 16162856459 and 16161682449. Stacked branch feature/i1d-scalar-pilot, against feature/i1c-artifact-replay. State IN_PROGRESS; no merge, dependencies, profile widening, I2 or earlier executable edits.

## Independently specified pilot

A synthetic small commerce access/reservation policy, not a production authorization system. All identifiers and counts are unsigned 32-bit integers; Boolean identity/authorization inputs must be established by the trusted host. No persistence, concurrency, authentication, database, legal eligibility or identity-verification guarantees. The pure rules are:

1. Permission: permit an operation iff authenticated, not blocked, and (operator is administrator or actor ID equals resource-owner ID). Deny all other combinations. Prove iff to a proposition over inputs, denial on missing authentication or blocking, and nonadmin ownership requirement.
2. Bounded inventory reservation: given stock S, capacity C and request Q, return S-Q as a natural number iff S<=C and Q<=S; otherwise unchanged S. Zero request is a no-op; not considered a movement. Prove exact natural result, no underflow, no increase, preservation S'<=C from valid prestate, and unchanged on invalid/excessive input. No claim of repair of invalid prestates.
3. Eligibility: active member, not blocked, household decile in [1,4], positive quantity and quantity <= remaining quota. This is an illustrative synthetic policy, not an official government rule. Prove necessary and sufficient conditions, failure outside bounds and on zero/excess request.

Use separate ordinary executable Lean declarations with literal BitVec 32 arguments (no added constructors) and independent full-Lean natural-number/propositional specs. Domain proofs must name those exact declarations and audit their axioms; no proof from translation alone. Compile fresh, audit kernel theorems, then emit and independently replay exact files through unchanged I1c. Tie proof/source/artifact revision; expose host typed interfaces validating raw input. Compare independently specified natural-number oracle including all boolean combinations, 633 or more boundary/random pairs, capacity/quantity and decile edge cases, and a composed operation (authorization + eligibility + reservation) in actual C11, JS and Wasm integration. Keep modeled semantics separate from native-runtime observations. Host scenario sequencing is an integration test, not a formal state machine or transaction guarantee. Reject malformed/mutated cases.

## Agent study — frozen protocol before measurement

Required: 30 held-out matched task specifications (10 per rule family), 3 independent repetitions for each available arm. Arms: A ProofScript (ordinary Lean + domain proof + I1c export/replay); B ordinary Lean (same scalar source contract and domain proof, no ProofScript tooling); C conventional implementation (C11 reference task contract, test-driven, no formal certificate required). Report functional success, domain proof validity separately, artifact portability/replay separately, wall-clock duration, actual input/output token counts or explicitly missing, repair attempts, source/proof/artifact byte sizes, failure categories and all negative runs. Formal assurance is never scored as present merely because tests pass. Comparing functional success and cost is common; stronger proof/export deliverables reported separately to avoid falsely equalizing work. No claim of superiority based on a single model or deterministic fixture generator. Prior I1a candidate tools not adopted; additional verified arms only if available within approved no-new-dependency setting, document exclusion.

Use same identified model/version, temperature/settings, context and interaction budget (at most 3 attempts, 12,000 cumulative generated tokens, 900s wall-clock per task/repetition/arm; record input tokens separately), same independent task and test contract, fresh sessions with no previous responses, pre-generated balanced arm order. Do not expose reference solutions or evaluator tests to agent; no repo browsing outside supplied read-only context. Freeze task IDs, parameters, independent oracle and acceptance statements before measurement; keep training/pilot examples out of held-out set. No post-hoc exclusions or switching models per arm. Any run blocked, timed out, invalid or refused is retained. Report denominators and environment; if an arm is not available, record evidence and do not silently substitute synthetic agents. Do not execute arbitrary agent-supplied code in trusted CI or with secrets; run judging in disposable isolated environment with fixed toolchain, no network and bounded resources.

Full benchmark requires actual independent model invocations and measured token telemetry. This chat environment has no Lean/Lake, no model API credentials, and no local codex/claude executable; GitHub Actions can execute the pinned Lean tests but is not an independent LLM endpoint. Prepare reproducible task packets, runner/judge contract and reports; do not fake agent invocations or call a deterministic generator an agent. The owner has not approved reduced evaluation. If no authorized isolated agent runner becomes available, the agent gate remains BLOCKED and I1d cannot be READY_FOR_APPROVAL, even if pilot CI succeeds.

## Gate ledger

| Gate | State |
|---|---|
| Independently specified 3 rules | Specification frozen; implementation pending |
| Domain proofs and axiom audit | Pending |
| Actual C/JS/Wasm integration and independent replay | Pending |
| 30 held-out tasks × 3 repetitions per available arm | Protocol frozen; runner availability blocker |
| Comparative report incl. negative runs | Pending actual measurements |
| Exact-head CI and all inherited I1c gates | Pending |
| Owner go/no-go | Not requested |
