# T3 verification report — semantic witnesses and structural toy compilation

Date: 2026-12-08. T3 only authorized. Status: implementation verified; READY_FOR_APPROVAL conditional on successful final documentation-head CI and tree preservation. Owner explicitly approved strengthened T2 at 417c41db4c134a7bf99c166b44f3e469c12bc3cc, run 47931630006 success. T0/T1 approvals retained. No T4 or production authorization.

## Actual verification
Implementation 12e14d82e702547b4964fc808570598825f4384a; exact run https://github.com/dwijayuda/proofscript/actions/runs/47932820294, job 147025490608, completed success on first attempt. Pinned Lean 4.36.0, genuine empty-dependency Lake manifest, clean build (10 jobs), defining-module theorem prints and namespace-wide audit passed. 39 named Example theorems total: 21 no reported axioms, 17 propext only, 1 propext + Classical.choice + Quot.sound. 35 additional T3 theorems relative to T2: 21 no reported axioms, 13 propext only, 1 all three permitted standard logical axioms. The stack_safe_run proof uses omega for a natural-number stack-height arithmetic subgoal; actual axiom report includes all three. No unauthorized axiom dependencies detected by existing audit. Counts are named theorems, not a measure of theoretical completeness or proof strength. Existing 21 Foundation and 64 Translation theorems remain unchanged; 124 named theory theorems total, including the 4 original Example theorems.

Audit printed 59 named Example declarations, 30 Foundation, 112 Translation. Namespace sweep counts 464 Example, 30 Foundation, 265 Translation, overlapping imports. These are not distinct declaration totals. All defining-module audits passed. Source token scan passed. The proof kernel, standard library, axiom inspection and hosted installer/runner remain trusted; see T1 report for imported-declaration audit limitation. No independent kernel or external proof replay.

## Theorem inventory
All names below are in ProofScript.Theory.Example. These are observed #print axioms results, not guesses from proof syntax.

| Theorem | Axioms reported |
|---|---|
| run_compile | propext |
| compile_correct | propext |
| check_sound | propext |
| compiled_realizes | propext |
| normalize_nonempty | none |
| normalize_singleton | none |
| singleton_refinement_eq | none |
| singleton_common_witness | none |
| normalized_witness_equivalence | none |
| witness_input_pairs | none |
| realized_witness_bridge | none |
| compile_stack_safe | none |
| stack_safe_run | propext, Classical.choice, Quot.sound |
| compiled_stack_effect | none |
| compiled_preserves_stack | propext |
| canonical_check_accepts | none |
| check_stack_safe | none |
| stack_input_coverage | none |
| source_witness | none |
| stack_witness_of_correct | propext |
| compiled_witness | propext |
| checked_witness | propext |
| compiled_observational_equivalence | propext |
| alternative_correct | propext |
| alternative_witness | propext |
| implementations_equivalent | propext |
| alternative_rejected | none |
| mutation_literal_rejected | none |
| mutation_operation_rejected | none |
| mutation_missing_add_rejected | none |
| malformed_rejected | none |
| malformed_underflow | propext |
| malformed_not_safe | none |
| max_word_wrap | propext |
| zero_word_boundary | propext |
| max_plus_max | propext |
| mutual_broad_refinement_not_equality | none |
| identical_code_not_source_equivalence | none |
| identical_code_different_inputs | propext |

## Mathematical results and exact scope

W1: Normalize maps every reported observation into the common type using a total function, as a relational image. WitnessBridge requires inhabited precondition, bidirectional configuration coverage and a nonempty witness with equal normalized observations for each admitted linked configuration. normalized_witness_equivalence uses the same logical input in both bridges and pointwise equality of the two witness behavior sets. witness_input_pairs ensures covered endpoints exist at every advertised logical input; a common comparison is not inferred from two arbitrary refinements. Total observation maps can still forget distinctions; adequacy of the declared observer is a separate requirement. No raw heterogeneous equality or contextual equivalence inferred.

W2: singleton_refinement_eq proves nonempty Eq refinement of a singleton is equal to it pointwise. singleton_common_witness combines two such refinements. realized_witness_bridge constructs a bridge from T2 TotalRealizes, an inhabited logical domain and DecodesRelation, using decodedObservation that maps failed decoding to error and preserves the non-return tags. It is conditional on stated semantic/decoder models, not automatically adequate for real languages. Nonempty report and total observer ensure nonempty normalized image.

Toy compiler: Expr has input, Word literals and modular addition. Instr has input, push and add. run is structurally recursive over finite instruction lists, underflow returns none; this is the whole mathematical execution model, not physical machine execution. Original continuation lemma run_compile retained. New StackSafe judgment requires correct starting heights and two operands for add, proves structural compilation preserves continuation height obligations and adds one stack item. stack_safe_run proves any safe code succeeds with specified output height from any correctly sized initial stack. compiled_preserves_stack proves exact existing stack preservation. These are all-program/all-input proofs within the defined grammar; resource bounds, infinite execution, branching, real runtime stack representation and memory are excluded.

Concrete witness: source observations are Word; target observations are Option (List Word), and target configuration is Word × Unit. Source witness is singleton return of eval; target bridge is proved using compile_correct, not merely assigned by assumption. StackObserve reports none as stuck, singleton stack as return, other stack shapes as error. Source and stack normalized behaviors equal for each linked input. The configuration tag is intentionally trivial, not an assertion of real ABI representation. A distinct program alternative appends redundant push 0/add; its all-input correctness follows from continuation lemma and modular addition identity. Both implementations have equivalent normalized behavior for related configurations. This illustrates the WASM-independent semantic architecture, not actual Wasm semantics.

Checker: canonical instruction-list equality, accepts all generated canonical lists, check_sound establishes exact result and check_stack_safe establishes safety for any initial height. checked_witness gives accepted candidate a witness bridge. Rejection tests: changed literal, changed operation, missing add, malformed stack code. Explicit underflow and no StackSafe derivation for malformed add from empty stack. The semantically correct alternative is rejected on the input expression; canonical checker is not complete for semantic equivalence. No exact text/binary parsing, source artifact identity, general semantic decision procedure or compiler proof certificate format claimed.

Boundary fixtures: max Word + 1 wraps to 0, zero + 1 gives 1, max + max gives max minus 1. These are kernel-checked closed examples; structural correctness is not limited to tested values. N10 broad relation relates unequal singleton observations in both directions but equality fails. N11 broken compiler maps different literal expressions to identical code with unequal source observations; same code under different configurations can give different normalized results. These refute an invalid general witness inference; no actual Wasm toolchain used. Original N1/N2 and T2 nonvacuity/counterexamples retained.

## Gates
| Gate | Evidence |
|---|---|
| Prior T2 approval and exact CI | approved commit above, run 47931630006 |
| Research and mathematical premises | T3-RESEARCH.md, W1/W2 definitions and explicit limits |
| Full toy fragment structural compiler correctness | run_compile, compile_correct, compiled_preserves_stack |
| Stack safety and definedness | StackSafe, compile_stack_safe, stack_safe_run, compiled_stack_effect, check_stack_safe |
| Generalized normalized witness | Normalize, WitnessBridge, normalized_witness_equivalence, witness_input_pairs |
| Singleton witness and T2 bridge | singleton_refinement_eq, singleton_common_witness, realized_witness_bridge |
| Concrete linked source/target and alternative | source_witness, compiled_witness, compiled_observational_equivalence, alternative_correct/witness, implementations_equivalent |
| Checker soundness and noncanonical limit | check_sound, canonical_check_accepts, checked_witness, alternative_rejected |
| Negative mutants and boundary cases | mutation_literal_rejected, mutation_operation_rejected, mutation_missing_add_rejected, malformed_rejected, malformed_underflow, malformed_not_safe, max_word_wrap, zero_word_boundary, max_plus_max |
| N10/N11 and distinguish common refinement | mutual_broad_refinement_not_equality, identical_code_not_source_equivalence, identical_code_different_inputs; N2 retained |
| Exact implementation CI and axiom audit | run 47932820294 success, full inventory above |
| Scope and immutable legacy | only Example.lean and documentation changed; verify final trees |
| Final documentation head | must inspect exact-head CI before approval request |
| Owner approval | pending; T4 not authorized |

No real target semantics, typed portable Core, production implementation, dependency selection or merge. Remaining work: T4 actual Lean declaration correspondence and typed Core/reuse audit; T5 actual language subsets; T6 target proofs; T7 exact artifacts; T8 review. Focused literature review, no measured architectural optimality, no independent toolchain verification.
