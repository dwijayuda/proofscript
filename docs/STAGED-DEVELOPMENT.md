# ProofScript staged development protocol

Status: T0–T8 and I1a–I1c APPROVED; I1d.1 technical closeout IN_PROGRESS; I1d.2 DEFERRED (0/54); I2 roadmap APPROVED; I2 implementation awaiting I1d.1 approval and named I2a authorization; I2 implementation and later stages NOT_STARTED.

## Gate rules
Use states NOT_STARTED, IN_PROGRESS, BLOCKED, DEFERRED, READY_FOR_APPROVAL, APPROVED. DEFERRED requires an explicit owner decision identifying preserved obligations and dependency changes; it never means successful completion. Only owner approval can transition READY_FOR_APPROVAL to APPROVED, recorded with exact reviewed commit and scope. A subsequent change invalidating a prerequisite reopens it. Gate approval is distinct from merge approval. Prior implementation stage must be APPROVED before starting the next implementation stage. The only current exception is the owner-authorized deferral of I1d.2; I1d.1 must still be APPROVED before I2 implementation. Planning/research may proceed only within explicitly authorized scope without implementing the next stage. T0 is initial review, T1–T3 sources are drafts, not approved. If owner explicitly approves T0 on reviewed documentation, begin T1. No production work until T8 approval plus separate I1 authorization.

T0 is a documentation-only gate; theorem compilation/axiom/CI execution requirements apply to stages claiming checked code, not to T0 research. Every stage requires: actual repository/PR state, previous approval verification, stage-specific semantic and engineering gates, precise theorem/axiom audit (no sorry/admit/unauthorized axioms; document reflection/compiled proof TCB), reproducible tests and fresh exact-head CI where code changes, evidence links, clear limitations, preserved legacy archive, committed handoff. A code build alone is not semantics adequacy. No progress percentages without a defined denominator. If docs-only change triggers CI, record its state honestly; do not treat it as prior build proof.

Record each review in STAGE-HANDOFF.md with stage, state, exact head, PR, evidence, outstanding issues, scope and owner approval (if given). Approval record may refer to reviewed implementation commit with a subsequent documentation-only approval commit; do not invent self-referential hash. If gate is BLOCKED, stop and report. If READY_FOR_APPROVAL, stop and ask: "Approve [stage] at [SHA] and authorize [next stage] only?" Do not ask for approval before gates satisfied; distinguish blockers from gate requests. Never auto-merge.

## Current stage sequence
### T0 — Research and theory specification review

Review the architecture decision, formal theory and literature against primary mathematical/compiler research. Resolve inconsistencies in behavior semantics, direction of refinement, vacuity, heterogeneous relations, input compatibility, partial translations, source UB, trace observations, contextual limits, proof/checker trust. Compare reuse options (Lean, Trust-Lean, Peregrine, VeIR, CompCert, WasmCert, CakeML) without adopting dependencies. Document theorem statements, explicit assumptions, counterexamples and planned concrete instantiations. Do not create or change compiler code. Treat already-written Lean as a draft, not evidence.

**Acceptance:** T0 literature and design review recorded with primary links and limitations; theorem/assumption inventory and scope coherent; distinguish normative decisions from hypotheses; open questions assigned to later gates; no unsupported optimality claim. Request owner approval for T1.

### T1 — Machine-checked relational foundations

Recover PR #3 and exact head; inspect workflow run 47915465179 and latest logs. Known setup failure: missing lake-manifest.json before Lean compilation. Fix reproducible Lake setup (generate and commit a genuine manifest with pinned Lean 4.36.0, or justify a reproducible equivalent); do not fabricate a manifest or disable build. Check availability of toolchain; change pin only with documented compatibility evidence. Build existing Foundation, Translation and Example to keep package coherent, but limit mathematical additions to relational foundation. Review definitions of behavior, refinement, equivalence, composition, relational image, property transfer and nonemptiness. Add negative examples for vacuity and distinct refinements. Audit axiom dependencies by theorem, not just grep; reject sorryAx and unapproved assumptions, including native reflection escape paths.

**Acceptance:** Fresh clean lake build and exact-head CI green; pinned toolchain and manifest reproducible; theorem inventory + actual #print axioms results, no unauthorized axioms/placeholders; counterexamples checked; no claim of actual language semantics. T2/T3 existing draft building is not stage approval. Request T2 approval.

### T2 — Partial translations, operational obligations and certificates

Require T1 approval recorded. Strengthen partial pass composition with intermediate admission transfer and related-input witness/compatibility; prove property transport, identity/composition, sound validator and target existence/definedness requirements separately. Specify or formalize small-step/relational observation interface sufficient to distinguish termination, errors, stuck/UB and divergence; do not claim general simulation theorem from only forward simulation. If needed restrict to pure total fragment with explicit adequacy and defer full infinite traces. Formalize base/product/function representation relations with a concrete instantiation. Show checker rejection and counterexamples to missing premises; avoid speculative heavyweight abstraction.

**Acceptance:** Machine-checked theorem statements and counterexamples; composition cannot bypass admission/input relations; nonvacuity and termination claims explicit; validator soundness with stated Good; exact-head CI/axiom audit; limitations of operational model written. Request T3 approval.

### T3 — Concrete semantic witness and toy compiler

Require T2 approval. Inspect Example.lean; prove structural compilation for distinct expression and stack instruction semantics, continuation lemma, result/definedness and stack safety. Instantiate relational theory with actual source and target and a common witness; include differing representations or alternative equivalent implementation and demonstrate counterexample when witness bridges omitted. Prove canonical instruction checker soundness, reject changed operation/literal/malformed stack code, verify boundary BitVec inputs. This is toy semantics, not Wasm, C or JS. Do not build real backends.

**Acceptance:** Kernel-checked compiler/witness and validator theorems for full toy fragment; negative mutants rejected; witness equivalence distinguished from common refinement; exact-head CI/axiom audit; example docs and handoff. Request T4 approval.

### T4 — Typed executable Core and actual Lean correspondence

Require T3 approval. Audit existing reusable frameworks and licenses first. Design minimal typed Core (Bool, BitVec32, literals, variables, lets, branching, explicit modular arithmetic, acyclic calls as justified) in Lean. Prove evaluation/typing properties and precise source-to-Core correspondence for actual named Lean definitions, not replacement models. Compare shallow proof-producing extraction with deep-by-construction; use the least costly defensible approach. Explicit dependency closure, proof-only erasure and override/extern policy. Manual concrete quotation proofs acceptable at this theory stage; no production elaborator/CLI.

**Acceptance:** Core semantics and evaluator coherent; machine-checked correspondence to real Lean declarations; actual source and core bindings; negative unsupported forms/axioms; clear termination and input assumptions; exact-head CI; reuse decision grounded in theorem scope. Request T5 approval.

### T5 — Faithful restricted target semantics

Require T4 approval. Research normative C, ECMAScript and WASM specs and existing formalizations. Split T5 into T5a C, T5b JS, T5c Wasm; stop after each subgate for approval. Model only the scalar operations/grammar that Core needs, including C widths/promotions/UB, JS Number exactness/ToUint32/coercion, Wasm i32 representation and traps. Define input/output relations, host constraints, evaluation order, definedness, termination, excluded features, exact spec versions and correspondence gaps. No circular definitions assigning desired Core meaning to target operators. Use independent semantic facts and actual toolchain conformance tests when available; tests are not formal fidelity proof.

**Acceptance:** Each subgate: target subset independently motivated from normative semantics, explicit assumptions and excluded cases, machine-checked primitive/value relation lemmas and adversarial boundaries; exact-head CI. Approve T5a then T5b then T5c separately. All three must pass before T6.

### T6 — Certified multi-target translation

Require all T5 subgates approved. Prove actual Core-to-target AST translations preserve source behavior for C, JS and Wasm, using compositional primitive rules, typing, definedness and all modeled executions/termination under explicit conditions. Compose with T4 named Lean definition correspondence and source property. Establish heterogeneous normalized observation agreement and optionally compare Wasm witnesses through proved bridges; stock Wasm bytes alone are not proof. Prefer canonical verified emission, use independent translation validation for alternatives only where justified. No production emitter framework.

**Acceptance:** Machine-checked source-to-target AST theorems, at least one concrete named Lean function through each target with shared behavior and property transfer; exact proof scopes and target assumptions; mutants and runtime differential tests where possible; no claims about source text or native execution yet; exact-head CI. Request T7 approval.

### T7 — Exact source artifact and certificate theory

Require T6 approval. Design canonical printers/restricted recognizers or justified parser relation for C/JS and Wasm encoding. Prove roundtrip/grammar correspondence where feasible; if external parser assumed, label conditional and record exact TCB. Bind actual bytes, helper/closure, flags, ABI, source theorem and target AST; check independent evidence replay, changed bytes, helper, source identity and manifest mutations. Do not equate hash identity with semantic proof or custom grammar roundtrip with normative semantics. Separate native compiler/runtime and host obligations.

**Acceptance:** At least one end-to-end artifact evidence path with exact bytes and checked theorem, all remaining trust assumptions explicit; actual target files built/tested when feasible; altered artifacts rejected; independent replay and exact-head CI; distinguish strict proof vs conditional coverage. If strict requirement unmet, stage BLOCKED or request explicit owner-approved scope revision, never waive silently. Request theory closeout approval.

### T8 — Theory closeout and readiness review

Require T7 approval. Independently audit T0–T7, theorem dependencies, source/target semantics, evidence labels, exact CI, actual artifacts and counterexamples. Revisit architecture/reuse assumptions, quantify proof effort and gaps from observed work, review publication-worthy research and shortcomings. Freeze supported profile and public claim language, update design and migration decisions. No production changes.

**Acceptance:** All theory gates approved against pinned head; no unresolved blocker for declared scope; reproducible build/proof replay, claim matrix, open limitations and recommendation; owner explicitly approves theory completion and whether to begin I1. No automatic merge or implementation.

### I1a — Comparative feasibility and reuse

Inspect exact licenses, pin versions, attempt actual isolated builds and matched scalar experiments for Lean, Peregrine, Trust-Lean, VeIR; distinguish build, proof, emission, native and blocked status. Evaluate vcgen and evidence workflow. No production frontend or dependencies.

**Acceptance:** Reproducible experiment source/logs, matched workload, per-tool scope/compatibility/licensing, blocked cases honestly recorded, reasoned reuse decision, measurable downstream gates. An unavailable tool is not a successful benchmark; if material uncertainty prevents decision, mark BLOCKED. Stop for explicit owner approval and separately authorize the next named stage.

### I1b — Proof-producing admission

Use elaborated Lean Expr and trusted declaration environment, emit typed Core and checked source theorem; refuse unsupported types, recursion, extern/unsafe/axiom and unknown dependency closure. No new parser/kernel; ordinary Lean first.

**Acceptance:** At least 12 unseen scalar declarations covering every Core constructor and 12 negative cases, including wrong argument order, shadowing, helper substitution, unsupported operations and malicious proof assumptions. Exact named theorem, dependency closure, nonempty input coverage; independently recheck proofs. Preserve T0–T8. Stop for explicit owner approval and separately authorize the next named stage.

### I1c — Scalable artifacts and independent replay

Generalize beyond six fixtures; implement check/emit/verify and canonical C11/JS/Wasm evidence. Enforce resource bounds before expansion, or prove sharing in separately reviewed additive theory. Use trusted isolated environments; do not execute producer scripts in verifier.

**Acceptance:** All I1b positives on three targets, exact observed bytes and source proof replay; all prior 19 mutations plus source substitution, proof replacement, stale build, path and budget refusal tests. Enforce documented deterministic pre-expansion limits; growth tower must terminate/refuse under budget. Independent oracle tests at least 633 pairs where applicable; pinned exact-head CI and reproducible CLI user guide. Stop for explicit owner approval and separately authorize the next named stage.

### I1d.1 — Practical Scalar Pilot

Independently specified permission, bounded inventory and eligibility rules in PS-Scalar-0.1. Domain theorems must separately establish correctness, not merely translation fidelity.

**Acceptance:** At least three useful named rules with independently checked domain proofs, exact named admission, fresh independent kernel/byte replay, actual C11/JS/Wasm host integration, malformed input and wrong-domain mutants rejected, all prior proof/artifact/runtime/legacy preservation gates, exact-head push and PR CI. Review proof assumptions and evidence. Stop for explicit owner approval at named verified commit. Prior successful baseline is evidence, not approval of later head.

### I1d.2 — Comparative Agent Evaluation (DEFERRED)

Owner-authorized reduced exploratory protocol i1d-reduced-exploratory-v1: nine frozen held-out tasks × two independent repetitions × three original arms = 54 actual trials; 0/54 at deferral. Retain all existing experimental contracts, sources, runner/judge infrastructure, evidence, failure outcomes and original 30-task bank. Actual independent model invocations, same reviewed model/settings and budgets, external isolation, complete ledger and comparative report still mandatory. No change to protocol without explicit pre-measurement approval. No fabricated or synthetic trials. DEFERRED is not PASSED/APPROVED. Not a blocking dependency for I2 or later implementation; separate owner-approved resume/closeout required.

### I2 — Useful verified computation (planning only)

Review the proposed [I2 research roadmap](I2-RESEARCH-ROADMAP.md) and obtain explicit owner approval of both I1d.1 exact head and the I2 roadmap and named first implementation substage. No implementation before approval. Proposed dependency order I2a sharing/linear lowering, I2b exact numeric extensions, I2c first-order products/sums, I2d bounded collections, I2e bounded iteration/termination, I2f practical verified library. Split representation/operation changes into separately authorized subgates. Each subgate specifies actual workload, typed source/target semantics, input coverage, all-runs/nonvacuity and definedness, exact source and ABI/byte correspondence, separate resource model/guard, adversarial negative tests, independent replay, preserved regression gates, pinned exact-head CI and explicit limitations. At least one useful verified library; no automatic target or TCB expansion. No changes to approved PS-Scalar-0.1 promises; version new profile and bundle. Stop for explicit owner approval at each verified head and next named substage only.

### I3 — Demand-driven ecosystem interoperability

Compare direct native code and shared Wasm/host binding options; additional targets individually authorized based on integration evidence, licensing and cost.

**Acceptance:** At least two concrete host integrations with explicit ABI/admission and source/target evidence; each new native backend has separate normative model and certificate gate. Report native conditional vs modeled guarantees. Stop for explicit owner approval and separately authorize the next named stage.

### I4 — Stateful components and systems

Separate owner-approved profiles for state, memory, persistence, IO, concurrency and hardware as required; investigate Lean vcgen and existing verified infrastructure first.

**Acceptance:** Each extension has independently stated domain invariant, operational/trace model, applicable simulation/definedness/liveness, concrete use case, host contracts, tests and CI; no automatic whole-app proof. Stop for explicit owner approval and separately authorize the next named stage.

### I5 — Optional verified infrastructure and bootstrap

Evaluate benefit of verified replacements and self-hosting versus reuse; only build a seed/compiler subset if separately approved and justified.

**Acceptance:** Reproducible seed/successor with explicit TCB and semantic evidence if selected, or justified reuse/no-go decision. Binary equality alone is not correctness. No automatic merge. Stop for explicit owner approval and separately authorize the next named stage.

## Handoff
Read STAGE-HANDOFF.md and STAGE-PROMPTS.md. Each substage separately approved. Earlier roadmap superseded; no I1b until authorized.

## Active owner-authorized roadmap amendment — 2026-12-08

The owner explicitly authorized: split I1d into I1d.1 Practical Scalar Pilot and I1d.2 Comparative Agent Evaluation; verify latest technical head and exact-head CI before I1d.1 approval; defer I1d.2 without waiver and remove its blocking dependency; authorize I2 planning/research only; request explicit approval of revised I2 roadmap before implementation. No merge, external dependency adoption, new profile implementation, or fabricated results authorized.

- I1d.1: IN_PROGRESS pending latest exact-head review. Prior successful complete technical candidate 767b2bb61527e217104e94fbd6a3db5d8ee116ca (push 48072555688, PR 48072564749, both SUCCESS; actual PR pilot log 147498993046 inspected). Latest I1d branch head 3b8b537ef7de99485eb0077d29e466c507540536 exact push 48080093921 and PR 48080109285 pending at review; do not approve before actual success/independent audit. Owner approval must name exact reviewed commit. Preserve the earlier technically verified baseline.
- I1d.2: DEFERRED, not PASSED or APPROVED; 0/54 actual trials. Freeze the existing 30-task bank, selected nine tasks, matched three arms/two repetitions, source/proof/oracle requirements, per-trial budgets, exact records and all negative evidence. Keep preflight implementation and pending alternative subscription protocol amendment as research only, not approved replacement. Resume at frozen experimental revision, or explicit owner-approved pre-measurement amendment, not against silently expanded I2 compiler. No new live model calls/spending, no synthetic evidence. Original I1d experiment remains an outstanding research deliverable; it is not a predecessor for I2 or later implementation.
- I2 planning: IN_PROGRESS for planning/research ONLY; no executable changes. I2a–I2f and their substages NOT_STARTED. I2 implementation requires I1d.1 APPROVED at exact reviewed head and separate explicit owner approval of revised roadmap and first named substage. I1d.2 is the only dependency exception; every implementation subgate remains separately gated. Later I3–I5 remain NOT_STARTED.
- Separate stacked planning branch research/i2-verified-computation from recorded I1d head; PR against feature/i1d-scalar-pilot. No change to I1d branch or approved implementation, and no merge. I1d branch exact-head CI continues separately. Documentation-only review is not new technical proof. Recover actual head and CI rather than assuming these recorded states are current.

Active I2 proposal: [I2-RESEARCH-ROADMAP.md](I2-RESEARCH-ROADMAP.md). Supersedes historical I1d blocking instructions only as stated above.


## Owner approval of I2 roadmap — 2026-12-08

Owner replied “ok i approve” to the explicit request to approve the proposed I2 roadmap at 4d6dbbe5b0c45acbe95d805b234081c9b7dded6f. Record roadmap/design APPROVED at that exact revision (including proposed dependency order and separately gated scope). This is not approval of I1d.1 or authorization to start I2a: the immediately preceding request expressly held implementation pending I1d.1 independent exact-head review and explicit approval. I1d.2 remains DEFERRED, 0/54, no waiver or protocol change. I1d.1 head 3b8b537ef7de99485eb0077d29e466c507540536: push 48080093921 pending; PR 48080109285 running, subscription runner/containment preflight step passed, full technical gates not yet complete at inspection. Stop before I2 implementation; recover actual I1d.1 head and both CI outcomes, audit logs and preserved prerequisites, then request explicit owner approval of I1d.1 at its verified SHA and authorization of I2a only under the approved roadmap. No merge or dependency adoption. This is a documentation-only approval record, not a new technical proof.


## Owner approved I1d.1 and I2a only

Owner explicitly approved I1d.1 at 3b8b537ef7de99485eb0077d29e466c507540536 and authorized I2a only. I2 roadmap approved at 4d6dbbe5b0c45acbe95d805b234081c9b7dded6f (approval record 767431edd521fe2af36bf236171abbf3dd8a0860). Prior exact-head I1d.1 CI push 48080093921 / PR 48080109285 SUCCESS. I1d.2 DEFERRED, 0/54 and frozen. Work on separate branch feature/i2a-sharing, read docs/I2A-SHARING.md. Preserve all previous executable code, no profile widening beyond sharing, no external dependencies, merge, I2b or agent trials. I2a IN_PROGRESS until all approved roadmap acceptance gates and exact-head CI pass, then request owner approval.
