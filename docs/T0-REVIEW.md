# Stage T0 closeout — mathematical research and specification review

Date: 2026-12-08. Status: READY_FOR_APPROVAL (design gate only), pending owner approval. No T1 or production work. Reviewed starting head 4bea65a41c93183d2d9733c7d3765082a9eb3805, PR #3, branch research/formal-theory. Main at c4a4004f7057905230c239290c43593326825363. No previous stage approval. All required docs and three existing theory modules inspected. Latest starting-head run https://github.com/dwijayuda/proofscript/actions/runs/47922794799 failed before Lean compile: missing lake-manifest.json, job 146990025942. No successful proof check or axiom audit asserted. This is T1 blocker. No toolchain, workflow or Lean code modified. Legacy tree is required unchanged.

## Findings and resolution

| Weakness / ambiguity | Resolution at specification level | Later gate |
|---|---|---|
| Behavior predicate may hide divergence/UB | Separate adequacy, maximal observations, progress, definedness, must-return and resource constraints | T2/T5 |
| Refines direction sometimes described as equivalence | Explicit target subset relational image; Eq mutual inclusion only | T1 |
| Property transfer underspecified | Define Image and universal WP adjunction; source property transport requires bridge, not general hyperproperties | T1/T2 |
| Empty target, empty input domain, always refusing compiler/checker | Nonempty behavior, coverage, accepted positive cases and scope | T1/T2/T3 |
| Shared input-only PassCorrect | Heterogeneous config relation with same intermediate witness, admission transfer, endpoint factorization, both domain coverage directions | T2 |
| FunctionRelated too weak for full logical relations | Type-indexed value relation and computation relation; fundamental lemma later, no step indices prematurely | T2/T4 |
| Same-domain witness lemma too abstract | Total observer maps and common logical domain; explicit equivalence bridges, singleton nonempty specialization | T3 |
| Forward simulation/termination not implied | Adequate transition semantics, rank/progress, backward simulation or appropriate derived theorem | T2/I4 |
| Closed result equality vs contexts/security | Explicit closing contexts, full abstraction and hyperproperties separate | I4/later |
| Native compilation and proof replay TCB conflated | Distinguish logical proof, exact source text, executable and host scope; per-theorem axiom inventory including native computation axioms | T1/T7 |
| Toy stack checker called compiler validation | Instruction-list equality only; no actual Wasm/target text, need independently justified grammar and exact bytes | T3/T7 |
| Source UB, dynamic language semantics and host Wasm assumptions | Reject source UB v0, target definedness, specify imported host/runtime, normative target models | T5 |
| Risk of overengineering | Single small structured Core, verified rules and exact-text checker; optional reification/Wasm, reuse before duplicate | T4/T6/T7 |

New specification: FORMAL-THEORY-V0.2.md. Theorem and counterexample inventory: T0-THEOREM-INVENTORY.md. Literature updates in FORMAL-THEORY-LITERATURE.md. Previous v0.1 and architecture research retained as historical design context; v0.2 is the recommended specification for approval, not a claim of completed Lean proofs.

## Reuse comparison (desk review, no dependency adoption)
| Candidate | Evidence / opportunity | Boundary and decision |
|---|---|---|
| Lean core / Mathlib | Existing kernel, BitVec, elaboration and libraries; proof dependency inspection | Use Lean as foundation; prefer small core for T1, adopt Mathlib only justified; actual native/reflection axioms audited |
| Trust-Lean | Lean DSLs to common IR, C/Rust generation; published design identifies trusted printer | First Lean-native reuse candidate at T4; audit actual theorem and source-text relation before adopt, no claim all backends verified |
| Peregrine | Official project table: verified Rocq middle end, partially verified Lean frontend, verified Wasm backend, partial C/Rust | Strong reuse comparator, not end-to-end Lean proof; review cross-prover correspondence, emitted text, licenses and supported fragment T4/T5 |
| VeIR | SSA/rewrite semantics and bitvector decision tools in Lean | Reuse if need verified optimization/SSA; not mandatory scalar Core or new IR |
| CompCert | Formal C/assembly semantics and simulations; manual describes source-UB behavior improvement | C subset and downstream compiler candidate T5a/T6; verify scope, parser, assembler/linker/host and license |
| WasmCert + CertiCoq-Wasm | Formal Wasm semantics in Rocq/Isabelle, verified ANF backend | T5c reference/reuse; cross-logic and version/encoding bridge needed |
| CakeML | HOL proof-producing translation and verified compiler | Architecture precedent, optional downstream route; not direct Lean theorem transfer |

The selected hybrid architecture remains preferred qualitatively: native sources primary, Lean proof authority, restricted Core, proof-producing extraction, compositional canonical emitters, exact artifact evidence, optional translation validation/Wasm. No optimality, novelty, measured proof-cost or performance claim. A simple Lean profile/library or external framework may win on evidence. No dependencies selected. Primary links and source-specific limitations in literature review. No full external theorem replay or license audit; T4/T5 own them.

## Acceptance report
| T0 requirement | Evidence / status |
|---|---|
| Recover repository/PR/CI/approval ledger | PASS: inspected exact parent, PR #3 open draft, CI run above, no approval |
| Primary literature and critical theory review | PASS: literature updates with author/project sources and limits, findings above |
| Definitions, theorem/assumption inventory and scope coherent | PASS: v0.2 §§1–9, inventory R1–X2 |
| Explicit counterexamples and planned concrete instantiations | PASS: N1–N18 and stage gates; mathematical examples only |
| Normative design vs research hypotheses | PASS: v0.2 proposed normative scope, hybrid preferred but no proof of optimality |
| Unresolved questions assigned to later gates | PASS: inventory and findings; CI manifest T1, actual target models T5, artifact T7, security/host/bootstrapping later |
| Preserve legacy and valid prior work; no code/CI change | PASS by documentation-only diff; verify tree and unchanged active source after commit |
| Commit handoff and PR, stop for owner approval | Complete on publication; no owner approval invented |

General code/axiom/CI gates are NOT APPLICABLE as T0 execution requirements: no theorem code changed and no proof completion asserted. Latest pre-review CI remains failed; a new docs-only commit may trigger same workflow. Do not count a docs change as proof verification. T1 must repair setup, compile exact head, verify theorem inventory, actual axiom results and counterexamples. No later stage is authorized. The only remaining T0 decision is owner approval of the reviewed design. Request T1 only.
