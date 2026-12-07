# T0 theorem, assumption and counterexample inventory

Status: design inventory from source inspection; no Lean execution in T0. Existing theorem names are drafts, not verified results. Proposed statements are written mathematically in FORMAL-THEORY-V0.2.md; later Lean implementation may rename them without weakening requirements.

## Draft inventory

| Module / declarations | Scope and audit finding | Stage |
|---|---|---|
| Foundation: Beh, Refines, RelComp, Image, ObsEq, HasBehavior, Satisfies | Behavior sets; target inclusion via heterogeneous relation; no input or execution semantics. Keep minimal. | T1 |
| refines_refl, refines_comp, image_comp | Eq identity and existential composition; add relational associativity/identity and image monotonicity if useful; no fixed-R transitivity claim. | T1 |
| refines_property, refines_nonempty_source | Sound universal property transfer with bridge; existence direction correct; no converse target progress. Add image/WP adjunction as useful lemma. | T1 |
| obsEq_refl/symm/trans, obsEq_iff_mutual_refinement | Same observer only; require total normalization/compatible domain for cross-language claim. | T1/T2 |
| witness_equivalence | Existing theorem is transitivity over four same-domain sets. Actual normalized source/witness bridges absent. | T1 review, T3 instantiate |
| empty_refines, empty_has_no_behavior, common_refinement_not_equivalence | Correct intended counterexamples. Compile and check exact theorem statements. | T1 |
| Translation: Semantics, PassCorrect, composePass, pass_correct_comp | Shared input and explicit intermediate admission only; no coverage, adequacy, nonempty target, different environments or must-return. Preserve as restricted theorem; add heterogeneous version with compatible same intermediate witness. | T2 |
| ValidatorSound, validated, validated_sound | Generic conditional theorem; Good may be vacuous, no artifact or source ID binding. Instantiate precise Good and positive/negative cases. | T2/T3/T7 |
| FunctionRelated, function_related_comp | Pointwise relational parametric condition for pure total pairs; not a type-indexed logical relations fundamental theorem. Extend base/product instances only initially. | T2/T4 |
| Realizes, realizes_property | Nonempty + all related observations; neither forces definedness nor adequacy unless chosen relation and operational model ensure them. Specify return-tag relation, domain/representation coverage and explicit resource premise. | T2/T3 |
| Example: Expr, Instr, eval, run, compile, run_compile, compile_correct | Toy same-BitVec scalar/stack programs; continuation lemma intended to prove structural preservation. No actual Wasm, no target normative semantics, no independent parser, no exact bytes. | T3 |
| Example: check, check_sound, compiled_realizes and examples | Canonical instruction-list equality, not general validation or source-text fidelity. Add distinct representation witness and equivalent alternative; mutated instruction and malformed code tests. | T3 |

The current files print axioms for selected theorems only. T1 must audit all public declarations and dependency closure; inspect actual generated axioms (including native computations) and any unsafe/native path. No successful build exists in inspected CI. No axiom result asserted here.

## Proposed proof obligation ledger

| ID | Statement / expected guarantee | Premises / exclusions | Gate |
|---|---|---|---|
| R1 | Eq identity; associative relation composition; refinement composition | Actual intermediate behavior witness; no arbitrary fixed-R transitivity | T1 |
| R2 | Image/weakest universal precondition adjunction and property transport | Relation explicit; property of individual observations, not arbitrary hyperproperties | T1 |
| R3 | Same-domain equivalence iff mutual Eq refinement; nonempty target implies nonempty source | No progress converse | T1 |
| P1 | Heterogeneous partial pass composition | Successful intermediate program, same intermediate config satisfying both relations, admission transfer, domain coverage; dependent relations use same witnesses | T2 |
| P2 | Nonempty + all-return + adequate semantics gives total realization | Output relation excludes failure, every maximal execution represented, resource assumptions; valid input encoding exists | T2 specification/T3 example, T5 actual |
| P3 | Sound checker acceptance implies declared Good | Checker proof, exact artifacts later, no completeness requirement; accepted positive example to exclude vacuity | T2/T3 |
| P4 | Base/product/function representation relations; typed environment relation | Pure first-order scope; no heap or higher-order contextual guarantee | T2/T4 |
| W1 | Normalized witness equivalence with total observers, equal shared domain | Both sound equivalence bridges; fixed observer, compatible input/environment, no hidden failures | T3 |
| W2 | Singleton shared witness + nonempty refinements implies observational equality | Same total observer, relation preserves its values, all-return if claimed | T3 |
| C1 | Typed Core evaluation and actual Lean definition correspondence | Pinned declarations/deps, admitted operations, proof erasure/override policy | T4 |
| C2 | Target primitive correctness/definedness under valid representations | Normative version, real operations, no circular target model | T5a–c |
| C3 | Structural translation preserves behavior and transports source property | C1+C2, typed rules, name/order, all-run termination/adequacy, explicit resource/host assumptions | T6 |
| A1 | Canonical bytes correspond to AST and source guarantee | Actual files/closure/flags/ABI; faithful grammar or explicit trusted parser assumption; checker soundness | T7 |
| X1 | Closed -> contextual/open, robust property, concurrency and liveness guarantees | Compatible contexts, linking contracts, adequate trace semantics, simulation/fairness as relevant; not implied by C3 | I4 or later distinct review |
| X2 | Native compilation and self-hosting theorem | Compiler/linker/runtime/host/hardware correspondence, bootstrap provenance, independent checks | T8 assess limitations; I5 future |

## Counterexample corpus (mathematical, not yet executed)

| ID | Counterexample | Invalid claim defeated | Gate |
|---|---|---|---|
| N1 | S={0}, T=empty | refinement implies target existence | T1 |
| N2 | W={0,1}, A={0}, B={1} | two refinements imply equivalence | T1 |
| N3 | R={(0,1),(1,2)}, Q=R; R;R contains (0,2) but R does not | arbitrary R transitive | T1 |
| N4 | Pre(d)=False or K=empty; universally quantified correctness holds with no valid input | input correctness implies useful coverage | T2 |
| N5 | S input s, T input t; K_st(s,t) true but K_sm relates only to m0 and K_mt only from m1, m0≠m1 | composition with unrelated intermediate inputs | T2 |
| N6 | First pass produces m with A_m false; second is vacuously correct on m but wrong result | compose without admission transfer | T2 |
| N7 | Source returns 0; target can return 0 or silently diverge, model records only returns | nonempty return relation proves must-termination | T2 |
| N8 | Source returns 0; target UB; R universally true | refinement implies definedness | T2 |
| N9 | Observer ignores errors by partial filtering; good return remains | observed equivalence proves absence of failure | T2/T3 |
| N10 | A={0}, B={1}, R=full relation; mutual R refinements hold | heterogeneous mutual refinement implies raw equality | T3 |
| N11 | Compiler maps x+1 and x+2 to same constant Wasm module; or identical Wasm calls import whose implementation differs | identical Wasm bytes imply source equivalence | T3/T5c |
| N12 | Checker accepts all pairs with Good=True, or rejects every pair with correct Good | abstract soundness proves useful artifact assurance | T2/T3 |
| N13 | Source logical f(x)=x+1; generated proof model computes x+2 and target matches that model | proof of unrelated model proves source correspondence | T4 |
| N14 | U32 max + 1: JS missing >>>0 yields 2^32; correct wrapping yields 0; bool coercion accepts invalid input | syntax mapping or finite ordinary tests prove target semantics | T5/T6 |
| N15 | Printer and parser both interpret '+' as subtraction; roundtrip holds; actual target grammar differs | internal AST roundtrip proves actual source fidelity | T7 |
| N16 | Identical return values but target writes secret to log, or timing varies by secret | closed return equality proves contextual security | I4/later; document now |
| N17 | Source has same allowed trace set {0,1} for both secrets, target chooses secret bit as trace; subset for each secret, noninterference broken | per-input refinement preserves arbitrary hyperproperties | T2 discussion/I4 |
| N18 | Source silent step matched by zero target steps forever without rank; or forward simulation matches target's good branch while target also has bad branch | local forward simulation proves target trace refinement/termination | T2 discussion/I4 |

All later tests must be scoped and genuinely checked, not copied expected outputs called proof. For T1, verify existing theorem source and listed T1 counterexamples; do not pre-implement T2–T7. Open issues are stage-owned, not silently waived.
