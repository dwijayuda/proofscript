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

T0 and T1 APPROVED (see STAGE-HANDOFF.md). T2 implementation CI passed at 25eae0bcdd16d45d99bda8e724dc73ed47375cc7; see T2-VERIFICATION.md for actual results and T2-RESEARCH.md for mathematical scope. T2 owner approval pending after final exact-head CI. T3 remains preexisting draft only. No production work.

T1–T3 counterexamples: empty target refines any source but lacks a witness; distinct singleton targets refine the same nondeterministic source but are not equivalent. Mutation in toy compiler must fail checker. The toy stack machine is not Wasm; no native source or executable guarantee. Formal extension to general transition systems, contexts, actual target languages and certificate artifact checking remains open.

Keep architecture decisions conditional on research evidence; stop expanding abstractions if a concrete instantiation fails. Compare reuse-first approaches before implementing a production Core. No new parser, proof kernel, CLI, native compiler, runtime or actual language backends in this branch.


Latest T3 update: T0–T2 approved; T3 implementation verified at 12e14d82e702547b4964fc808570598825f4384a (run 47932820294). T3-VERIFICATION.md records theorem/axiom inventory and gates; final exact-head CI and owner approval required. T4 not authorized. Earlier status notes are historical.


Latest T4 update: T0–T3 approved; T4 implementation verified at fe8252a4411edffd904555f1b1daa688bf219449 (run 47935174275). T4-VERIFICATION.md records 31 named Core theorems, actual source binding, dependency/axiom evidence, proof erasure and scope. T4 owner approval pending after final exact-head CI; T5a not authorized.


Latest T5a update: T0–T4 approved; T5a implementation verified at c281a1c13ef9dab9a6759b96328a25f34accb935 (run 47948653423). See T5A-VERIFICATION.md for 49 checked C11 theorems, actual finite C probes, normative mapping, limitations and gates. Final exact-head CI and owner approval required; T5b not authorized.


Latest T5b update: T0–T5a approved; T5b implementation verified at baec2ed69e12314b8a874511bba2d451a9b5599f (run 47954006835). See T5B-VERIFICATION.md for 48 new checked theorems, binary64 exactness and runtime conformance evidence, normative assumptions and limitations. Final exact-head CI and approval required; T5c not authorized.


Latest T5c update: T0–T5b approved; T5c implementation verified at 9df99e7d0207b8210e4b81c6107181bfa7943875 (push 47980116691, PR 47980122748). T5C-VERIFICATION.md records 45 named theorems, axiom inventory, runtime evidence and limitations. Final review-head CI and approval required; T6 not authorized. Earlier status notes are historical.


Latest T6 update: T0–T5c approved; T6 implementation/test CI verified at 3ff749752c86fe68ad33616f3898fe1f50f0ed07 (push 47982098483, PR 47982103882). See T6-VERIFICATION.md for 46 new theorem inventory, actual Core-to-C/JS/Wasm AST preservation, total/normalized behavior/source-property proofs, adversarial controls and real runtime comparison. Final review-head CI and explicit approval required; T7 not authorized. Earlier notes historical.


Latest T7 update: T0–T6 approved. First complete T7 exact push 47984134459 and strengthened PR 47984398626 succeeded. [T7-VERIFICATION.md](T7-VERIFICATION.md) records 37 new named theorems, exact byte/model grammar and named source correspondence, independent replay, 19 mutations and 39,879 emitted-file runtime comparisons. Final review-head exact CI and explicit approval required; T8 not authorized. Earlier notes historical.


T8 independent review: T0–T7 approved, T8 in progress pending final exact-head CI and owner approval. See T8-CLOSEOUT.md and SUPPORTED-PROFILE.md. No I1 production implementation or merge. Earlier pending stage notes historical.
