# Theory-first acceptance and roadmap

Owner authorized foundational research and theory design/formalization only, not the production transpiler. This branch is for review. Legacy tree must remain unchanged.

| Stage | Deliverable | Gate |
|---|---|---|
| T0 | Focused literature review and theory specification | Definitions, theorem statements, counterexamples, explicit trust boundaries |
| T1 | Lean relational foundation | Compile exact head, theorem/axiom inventory, no sorry/admit or unauthorized axioms |
| T2 | Partial translations, composition and validation | Proofs use actual admission transfer; nonvacuity and heterogeneous observation counterexamples |
| T3 | Concrete witness / reference example | Distinct syntax + semantics, actual structural compiler, correct output theorem, reject mutation |
| T4 | Typed portable Core | Concrete source extraction proof linked to real Lean declaration, typed Bool/U32 semantics, proof erasure and dependency policy |
| T5 | Real target semantic models | C + JS representative grammar/semantics; Wasm subset as independent route; faithful normative semantics and value encodings |
| T6 | Certified target translation | Compositional semantic proof, explicit termination/definedness and assumptions, target output checked |
| T7 | Exact artifact evidence | Grammar/printing or independently justified parser, byte/closure binding, proof replay and negative mutations |
| T8 | Theory closeout | Independent proof/assumption/evidence review and owner approval |
| I1 | Production compiler | Separate owner approval; no production implementation before theory gates appropriate to scope |

T0 review is READY_FOR_APPROVAL, see T0-REVIEW.md, FORMAL-THEORY-V0.2.md and T0-THEOREM-INVENTORY.md. No owner approval yet; T1 blocked by missing Lake manifest (starting-head run 47922794799). T1–T3 initial draft source remains unchanged in this branch. No local Lean executable was available. CI is intended to verify the pinned Lean 4.36.0 build; the release is documented at https://lean-lang.org/doc/reference/latest/releases/v4.36.0/. No claim of passing CI until exact commit workflow confirms. Initial theories are deliberately small, using Lean core without Mathlib. Audit theorem statements and axioms; proof source written without placeholders is not evidence of successful checking. CI build is not independent checker verification or external semantics adequacy.

T1–T3 counterexamples: empty target refines any source but lacks a witness; distinct singleton targets refine the same nondeterministic source but are not equivalent. Mutation in toy compiler must fail checker. The toy stack machine is not Wasm; no native source or executable guarantee. Formal extension to general transition systems, contexts, actual target languages and certificate artifact checking remains open.

Keep architecture decisions conditional on research evidence; stop expanding abstractions if a concrete instantiation fails. Compare reuse-first approaches before implementing a production Core. No new parser, proof kernel, CLI, native compiler, runtime or actual language backends in this branch.
