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

T0 APPROVED at b72fbebcfaac16c5e8700e121b83978ce938aa72. T1 implementation CI passed at 1e06d81c8f07ca22fded1f8b348632d7d4b1346a; see T1-VERIFICATION.md for actual checked theorem inventory, axioms and remaining trust boundaries. T1 owner approval pending, final documentation-head CI required. T2–T3 preexisting drafts build but their stage obligations are incomplete. No new parser, target backend or production implementation.

T1–T3 counterexamples: empty target refines any source but lacks a witness; distinct singleton targets refine the same nondeterministic source but are not equivalent. Mutation in toy compiler must fail checker. The toy stack machine is not Wasm; no native source or executable guarantee. Formal extension to general transition systems, contexts, actual target languages and certificate artifact checking remains open.

Keep architecture decisions conditional on research evidence; stop expanding abstractions if a concrete instantiation fails. Compare reuse-first approaches before implementing a production Core. No new parser, proof kernel, CLI, native compiler, runtime or actual language backends in this branch.
