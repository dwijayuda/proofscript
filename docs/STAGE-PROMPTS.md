# Copy-ready staged AI prompts

Use one prompt at a time in regular chat, Work or a coding agent with GitHub access. Do not submit all prompts as a single autonomous job. These are prompts for future stages, not proof of completion.

## T0 — Research and theory specification review

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T0 — Research and theory specification review.
Review existing T0 documents; do not begin T1.
Review the architecture decision, formal theory and literature against primary mathematical/compiler research. Resolve inconsistencies in behavior semantics, direction of refinement, vacuity, heterogeneous relations, input compatibility, partial translations, source UB, trace observations, contextual limits, proof/checker trust. Compare reuse options (Lean, Trust-Lean, Peregrine, VeIR, CompCert, WasmCert, CakeML) without adopting dependencies. Document theorem statements, explicit assumptions, counterexamples and planned concrete instantiations. Do not create or change compiler code. Treat already-written Lean as a draft, not evidence.

ACCEPTANCE GATES:
T0 literature and design review recorded with primary links and limitations; theorem/assumption inventory and scope coherent; distinguish normative decisions from hypotheses; open questions assigned to later gates; no unsupported optimality claim. Request owner approval for T1.
~~~

## T1 — Machine-checked relational foundations

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T1 — Machine-checked relational foundations.
Require explicit T0 approval first. Existing source and failed CI do not count as approval.
Recover PR #3 and exact head; inspect workflow run 47915465179 and latest logs. Known setup failure: missing lake-manifest.json before Lean compilation. Fix reproducible Lake setup (generate and commit a genuine manifest with pinned Lean 4.36.0, or justify a reproducible equivalent); do not fabricate a manifest or disable build. Check availability of toolchain; change pin only with documented compatibility evidence. Build existing Foundation, Translation and Example to keep package coherent, but limit mathematical additions to relational foundation. Review definitions of behavior, refinement, equivalence, composition, relational image, property transfer and nonemptiness. Add negative examples for vacuity and distinct refinements. Audit axiom dependencies by theorem, not just grep; reject sorryAx and unapproved assumptions, including native reflection escape paths.

ACCEPTANCE GATES:
Fresh clean lake build and exact-head CI green; pinned toolchain and manifest reproducible; theorem inventory + actual #print axioms results, no unauthorized axioms/placeholders; counterexamples checked; no claim of actual language semantics. T2/T3 existing draft building is not stage approval. Request T2 approval.
~~~

## T2 — Partial translations, operational obligations and certificates

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T2 — Partial translations, operational obligations and certificates.

Require T1 approval recorded. Strengthen partial pass composition with intermediate admission transfer and related-input witness/compatibility; prove property transport, identity/composition, sound validator and target existence/definedness requirements separately. Specify or formalize small-step/relational observation interface sufficient to distinguish termination, errors, stuck/UB and divergence; do not claim general simulation theorem from only forward simulation. If needed restrict to pure total fragment with explicit adequacy and defer full infinite traces. Formalize base/product/function representation relations with a concrete instantiation. Show checker rejection and counterexamples to missing premises; avoid speculative heavyweight abstraction.

ACCEPTANCE GATES:
Machine-checked theorem statements and counterexamples; composition cannot bypass admission/input relations; nonvacuity and termination claims explicit; validator soundness with stated Good; exact-head CI/axiom audit; limitations of operational model written. Request T3 approval.
~~~

## T3 — Concrete semantic witness and toy compiler

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T3 — Concrete semantic witness and toy compiler.

Require T2 approval. Inspect Example.lean; prove structural compilation for distinct expression and stack instruction semantics, continuation lemma, result/definedness and stack safety. Instantiate relational theory with actual source and target and a common witness; include differing representations or alternative equivalent implementation and demonstrate counterexample when witness bridges omitted. Prove canonical instruction checker soundness, reject changed operation/literal/malformed stack code, verify boundary BitVec inputs. This is toy semantics, not Wasm, C or JS. Do not build real backends.

ACCEPTANCE GATES:
Kernel-checked compiler/witness and validator theorems for full toy fragment; negative mutants rejected; witness equivalence distinguished from common refinement; exact-head CI/axiom audit; example docs and handoff. Request T4 approval.
~~~

## T4 — Typed executable Core and actual Lean correspondence

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T4 — Typed executable Core and actual Lean correspondence.

Require T3 approval. Audit existing reusable frameworks and licenses first. Design minimal typed Core (Bool, BitVec32, literals, variables, lets, branching, explicit modular arithmetic, acyclic calls as justified) in Lean. Prove evaluation/typing properties and precise source-to-Core correspondence for actual named Lean definitions, not replacement models. Compare shallow proof-producing extraction with deep-by-construction; use the least costly defensible approach. Explicit dependency closure, proof-only erasure and override/extern policy. Manual concrete quotation proofs acceptable at this theory stage; no production elaborator/CLI.

ACCEPTANCE GATES:
Core semantics and evaluator coherent; machine-checked correspondence to real Lean declarations; actual source and core bindings; negative unsupported forms/axioms; clear termination and input assumptions; exact-head CI; reuse decision grounded in theorem scope. Request T5 approval.
~~~

## T5 — Faithful restricted target semantics

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T5 — Faithful restricted target semantics.

Require T4 approval. Research normative C, ECMAScript and WASM specs and existing formalizations. Split T5 into T5a C, T5b JS, T5c Wasm; stop after each subgate for approval. Model only the scalar operations/grammar that Core needs, including C widths/promotions/UB, JS Number exactness/ToUint32/coercion, Wasm i32 representation and traps. Define input/output relations, host constraints, evaluation order, definedness, termination, excluded features, exact spec versions and correspondence gaps. No circular definitions assigning desired Core meaning to target operators. Use independent semantic facts and actual toolchain conformance tests when available; tests are not formal fidelity proof.

ACCEPTANCE GATES:
Each subgate: target subset independently motivated from normative semantics, explicit assumptions and excluded cases, machine-checked primitive/value relation lemmas and adversarial boundaries; exact-head CI. Approve T5a then T5b then T5c separately. All three must pass before T6.
~~~

## T6 — Certified multi-target translation

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T6 — Certified multi-target translation.

Require all T5 subgates approved. Prove actual Core-to-target AST translations preserve source behavior for C, JS and Wasm, using compositional primitive rules, typing, definedness and all modeled executions/termination under explicit conditions. Compose with T4 named Lean definition correspondence and source property. Establish heterogeneous normalized observation agreement and optionally compare Wasm witnesses through proved bridges; stock Wasm bytes alone are not proof. Prefer canonical verified emission, use independent translation validation for alternatives only where justified. No production emitter framework.

ACCEPTANCE GATES:
Machine-checked source-to-target AST theorems, at least one concrete named Lean function through each target with shared behavior and property transfer; exact proof scopes and target assumptions; mutants and runtime differential tests where possible; no claims about source text or native execution yet; exact-head CI. Request T7 approval.
~~~

## T7 — Exact source artifact and certificate theory

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T7 — Exact source artifact and certificate theory.

Require T6 approval. Design canonical printers/restricted recognizers or justified parser relation for C/JS and Wasm encoding. Prove roundtrip/grammar correspondence where feasible; if external parser assumed, label conditional and record exact TCB. Bind actual bytes, helper/closure, flags, ABI, source theorem and target AST; check independent evidence replay, changed bytes, helper, source identity and manifest mutations. Do not equate hash identity with semantic proof or custom grammar roundtrip with normative semantics. Separate native compiler/runtime and host obligations.

ACCEPTANCE GATES:
At least one end-to-end artifact evidence path with exact bytes and checked theorem, all remaining trust assumptions explicit; actual target files built/tested when feasible; altered artifacts rejected; independent replay and exact-head CI; distinguish strict proof vs conditional coverage. If strict requirement unmet, stage BLOCKED or request explicit owner-approved scope revision, never waive silently. Request theory closeout approval.
~~~

## T8 — Theory closeout and readiness review

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: T8 — Theory closeout and readiness review.

Require T7 approval. Independently audit T0–T7, theorem dependencies, source/target semantics, evidence labels, exact CI, actual artifacts and counterexamples. Revisit architecture/reuse assumptions, quantify proof effort and gaps from observed work, review publication-worthy research and shortcomings. Freeze supported profile and public claim language, update design and migration decisions. No production changes.

ACCEPTANCE GATES:
All theory gates approved against pinned head; no unresolved blocker for declared scope; reproducible build/proof replay, claim matrix, open limitations and recommendation; owner explicitly approves theory completion and whether to begin I1. No automatic merge or implementation.
~~~

## I1a — Comparative feasibility and reuse

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I1a — Comparative feasibility and reuse. Recover the approved planning branch and stage handoff, not the historical theory branch. Inspect exact licenses, pin versions, attempt actual isolated builds and matched scalar experiments for Lean, Peregrine, Trust-Lean, VeIR; distinguish build, proof, emission, native and blocked status. Evaluate vcgen and evidence workflow. No production frontend or dependencies.

ACCEPTANCE: Reproducible experiment source/logs, matched workload, per-tool scope/compatibility/licensing, blocked cases honestly recorded, reasoned reuse decision, measurable downstream gates. An unavailable tool is not a successful benchmark; if material uncertainty prevents decision, mark BLOCKED.
~~~

## I1b — Proof-producing admission

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I1b — Proof-producing admission. Recover the approved planning branch and stage handoff, not the historical theory branch. Use elaborated Lean Expr and trusted declaration environment, emit typed Core and checked source theorem; refuse unsupported types, recursion, extern/unsafe/axiom and unknown dependency closure. No new parser/kernel; ordinary Lean first.

ACCEPTANCE: At least 12 unseen scalar declarations covering every Core constructor and 12 negative cases, including wrong argument order, shadowing, helper substitution, unsupported operations and malicious proof assumptions. Exact named theorem, dependency closure, nonempty input coverage; independently recheck proofs. Preserve T0–T8.
~~~

## I1c — Scalable artifacts and independent replay

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I1c — Scalable artifacts and independent replay. Recover the approved planning branch and stage handoff, not the historical theory branch. Generalize beyond six fixtures; implement check/emit/verify and canonical C11/JS/Wasm evidence. Enforce resource bounds before expansion, or prove sharing in separately reviewed additive theory. Use trusted isolated environments; do not execute producer scripts in verifier.

ACCEPTANCE: All I1b positives on three targets, exact observed bytes and source proof replay; all prior 19 mutations plus source substitution, proof replacement, stale build, path and budget refusal tests. Enforce documented deterministic pre-expansion limits; growth tower must terminate/refuse under budget. Independent oracle tests at least 633 pairs where applicable; pinned exact-head CI and reproducible CLI user guide.
~~~

## I1d — Practical scalar pilot and agent evaluation

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I1d — Practical scalar pilot and agent evaluation. Recover the approved planning branch and stage handoff, not the historical theory branch. Build independently specified permission, bounded inventory and eligibility rules within PS-Scalar-0.1. Prove domain invariants separately from translation correctness. Compare ordinary Lean and available verified/conventional systems with matched tasks and budgets.

ACCEPTANCE: At least 3 useful rules with domain proofs, actual integration in C/JS/Wasm, 30 held-out matched tasks with 3 repetitions per available system or owner-approved documented reduced protocol before measurement, report proof validity, task success, tokens, elapsed time, repair attempts, size and negative results. Owner go/no-go; no scope widening.
~~~

## I2 — Useful verified computation

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I2 — Useful verified computation. Recover the approved planning branch and stage handoff, not the historical theory branch. Expand only in separate owner-approved subgates driven by pilot: sharing, product/sum types, numeric operations, bounded collections, recursion/loops. Reuse relevant libraries and vcgen when applicable.

ACCEPTANCE: Each subgate specifies semantics, actual useful workload, source/target/ABI preservation, exact artifacts, adversarial tests, resource bounds and CI. At least one useful verified library; no automatic target proliferation.
~~~

## I3 — Demand-driven ecosystem interoperability

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I3 — Demand-driven ecosystem interoperability. Recover the approved planning branch and stage handoff, not the historical theory branch. Compare direct native code and shared Wasm/host binding options; additional targets individually authorized based on integration evidence, licensing and cost.

ACCEPTANCE: At least two concrete host integrations with explicit ABI/admission and source/target evidence; each new native backend has separate normative model and certificate gate. Report native conditional vs modeled guarantees.
~~~

## I4 — Stateful components and systems

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I4 — Stateful components and systems. Recover the approved planning branch and stage handoff, not the historical theory branch. Separate owner-approved profiles for state, memory, persistence, IO, concurrency and hardware as required; investigate Lean vcgen and existing verified infrastructure first.

ACCEPTANCE: Each extension has independently stated domain invariant, operational/trace model, applicable simulation/definedness/liveness, concrete use case, host contracts, tests and CI; no automatic whole-app proof.
~~~

## I5 — Optional verified infrastructure and bootstrap

~~~text
You are continuing ProofScript in dwijayuda/proofscript. Follow docs/STAGED-DEVELOPMENT.md and docs/STAGE-HANDOFF.md. Recover actual branch/PR/head, CI and approval ledger before making changes. Read AGENTS.md, README.md, docs/ARCHITECTURE-DECISION.md, docs/FORMAL-THEORY.md, docs/FORMAL-THEORY-LITERATURE.md, docs/THEORY-GATES.md and stage-specific source. Work only on the named stage and authorized branch; preserve legacy tree SHA 50298d9793c67156fca6b1521d069d8e2a0097d3. Do not merge, change main, use force pushes, start later stages, or silently weaken gates. Fix regressions within scope. Use Lean for theory and initial compiler, no replacement proof kernel/parser. Work through all gate requirements autonomously; if truly blocked record evidence rather than claiming success. Report changed files, theorem statements, axiom audits, test/CI exact head and run URLs, assumptions, limitations and remaining blockers. Commit stage work, update PR and STAGE-HANDOFF.md. Stop at READY_FOR_APPROVAL and request explicit owner approval for the named next stage; do not treat CI success or an earlier broad request as approval.

CURRENT STAGE: I5 — Optional verified infrastructure and bootstrap. Recover the approved planning branch and stage handoff, not the historical theory branch. Evaluate benefit of verified replacements and self-hosting versus reuse; only build a seed/compiler subset if separately approved and justified.

ACCEPTANCE: Reproducible seed/successor with explicit TCB and semantic evidence if selected, or justified reuse/no-go decision. Binary equality alone is not correctness. No automatic merge.
~~~

Resume only current authorized stage, never assume approval or merge.


## Active revised prompt policy (supersedes historical I1d and I2 prompts)

I1d.1: recover PR #7, exact latest implementation head and push/PR CI; review proof/byte/runtime and inherited preservation logs, then stop for explicit owner approval at verified SHA. I1d.2 is DEFERRED, 0/54; do not execute trials or modify its frozen protocol while planning I2. I2 planning ONLY: read I2-RESEARCH-ROADMAP.md, recover frozen base and review architecture, normative sources, resource budgets, workload and acceptance criteria. No executable code, toolchain, dependency or profile changes. Separate planning PR; after I1d.1 verified and owner-approved, request explicit approval of this roadmap and I2a first implementation only. Each future substage is separately authorized. No merge.
