# ProofScript staged development protocol

Status: T0/T1 approved; T2 implementation passed clean build and axiom audit. See T2-VERIFICATION.md and STAGE-HANDOFF.md. T2 approval pending after final exact-head CI. T3 and later not authorized. This protocol governs future work. Initial theory PR #3, branch research/formal-theory. Do not merge or change main without explicit instruction.

## Gate rules
Use states NOT_STARTED, IN_PROGRESS, BLOCKED, READY_FOR_APPROVAL, APPROVED. Only owner approval can transition READY_FOR_APPROVAL to APPROVED, recorded with exact reviewed commit and scope. A subsequent change invalidating a prerequisite reopens it. Gate approval is distinct from merge approval. Prior stage must be APPROVED before starting next. T0 is initial review, T1–T3 sources are drafts, not approved. If owner explicitly approves T0 on reviewed documentation, begin T1. No production work until T8 approval plus separate I1 authorization.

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

### I1 — Lean-native production transpiler

Only after T8 and explicit production authorization. Establish a separate reviewed implementation branch/PR from approved baseline. Build minimal Lean-native source workflow (.lean first, .ps alias if proven workable), extraction, canonical C/JS/Wasm output, proof companion, check/emit/verify CLI and structured diagnostics using proven theory. Do not introduce own parser/kernel; keep untrusted frontend and exact artifact checker boundaries. Avoid extra targets and optimizers until gate.

**Acceptance:** Real reproducible CLI with source-to-artifact workflow for declared subset; exact certificates checked, negative fixtures, build and CI, documented trust/unsupported features and user guide; request I2 approval.

### I2 — Additional target backends

Require I1 approval. Add Rust, Go, Python, PHP, C++ in separate owner-approved subgates in that order unless evidence warrants reprioritization. Each backend starts from normative subset and type/operation/value relation proof; then canonical AST emission and exact-text evidence, real tools and integration tests. No blanket assurance across languages or hidden Wasm runtime.

**Acceptance:** Per-target source/AST/text proof or clearly conditional coverage under approved policy, compiler/interpreter tests, mutation checks, dependencies and supported profile; separate confirmation for each backend. Request I3 approval after all intended targets.

### I3 — Practical software and agent evaluation

Require I2 approval or explicit approved reduced target scope. Build one useful pure cross-platform library with realistic host adapters; benchmark ordinary Lean+libraries and competing systems on matched tasks, proofs, budgets and evidence; report negative results. No whole-app verification claims.

**Acceptance:** Reproducible library integrations, spec and proof artifacts, measured agent/task performance and maintenance effort, host contracts, known exclusions; decide go/no-go with owner. Request I4 approval.

### I4 — Systems and effect profiles

Require I3 approval. Research and stage explicit memory/ownership/ABI, allocation, IO, exceptions, concurrency, MMIO and resources as separate subgates, beginning with the smallest necessary system component. Formal operational/trace semantics, simulation, definedness and liveness as relevant. Never quietly extend portable profile or equate output equality to safety.

**Acceptance:** Each new capability has model, theorem, real concrete use case, adversarial tests, exact CI and approved scope. Request I5 approval only after required system capabilities are demonstrated.

### I5 — Self-hosting and bootstrap

Require I4 approval. Design seed compiler and self-hosting path (direct native or C subset) using existing toolchains, explicit compiler/assembler/linker/runtime dependencies, reproducible staged compilation and independent checking/diverse bootstrap. Implement only smallest approved subset; no claim full C or Lean compatibility.

**Acceptance:** Reproducible seed and successor build, actual self-hosting within supported subset, semantic proof and provenance/trust report, negative tests, no claim matching binaries proves correctness; owner reviews future infrastructure goals.

## Handoff / regular chat
See [stage prompts](STAGE-PROMPTS.md) and [current handoff](STAGE-HANDOFF.md). Copy only the next authorized stage prompt; full common protocol is included in each. In regular chat, "continue T1" means resume current T1 work, not approve T1 or authorize T2. If owner explicitly approves T1 and authorizes T2, record approval and use T2. For T5/I2/I4 subgates treat each as distinct stage with owner checkpoints.
