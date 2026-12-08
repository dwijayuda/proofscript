# T5c verification — restricted WebAssembly Core 1.0

Owner approved T5b at fd28997ef5cb72403c132dfec299c576100a1ed4; exact push CI 47954446257 and PR CI 47954457161 passed. T5c only authorized. Implementation verified; READY_FOR_APPROVAL conditional on final documentation review-head CI and preservation. No T6 or production work.

## Actual verification evidence

- First implementation 43f27f10f3a31b9b776bcef9964e4e518f75f8e4, [run 47979728918](https://github.com/dwijayuda/proofscript/actions/runs/47979728918): Lean clean build, audits, prior regressions and default Wasm probe passed, but complete workflow failed because Node rejected --expose-wasm. Locally Node v22 also showed jitless disables WebAssembly. No claim of first-attempt complete success.
- Configuration fix 5f17d362b69cd0c53bbe01e42f9862353f6588a3: [push 47979797259](https://github.com/dwijayuda/proofscript/actions/runs/47979797259), [PR 47979803164](https://github.com/dwijayuda/proofscript/actions/runs/47979803164) passed with default, --liftoff-only and --no-liftoff. These are different compiler modes of one engine, not three independent engines.
- Strengthened implementation 9df99e7d0207b8210e4b81c6107181bfa7943875: [exact push run 47980116691](https://github.com/dwijayuda/proofscript/actions/runs/47980116691) job 147187094563 and [PR run 47980122748](https://github.com/dwijayuda/proofscript/actions/runs/47980122748) passed. Logs inspected: Lean 4.36.0 clean build (18 jobs), manifest with no external packages, all defining-module audits pass and isolated unauthorized-axiom negative control rejected, prior C and JS regression probes pass, all three actual Wasm execution modes pass. 45 new named theorems, 297 named theory theorems total; 80 named Wasm1 declarations printed, 1019 namespace declarations in Wasm1 defining-module sweep including imported theory declarations, not distinct new theorems. All seven defining-module sweeps passed.
- Main baseline c4a4004f7057905230c239290c43593326825363 and exact legacy subtree 50298d9793c67156fca6b1521d069d8e2a0097d3 preserved. Compare approved T5b vs strengthened implementation: Foundation, Translation, Example, Core, C11, ES2025, C and JS probes, Lean toolchain and lakefile unchanged. Audit module whitelist extended by Wasm1 only; runtime workflow appended, no prior steps removed.
- No local Lean installation or direct GitHub network access in current regular-chat runtime; proofs were actually checked by pinned GitHub Actions, not claimed as local runs. Review exact final documentation-head CI before approval.

## Actual theorem-level axiom inventory

Observed #print axioms output: 19 no reported axioms, 23 propext only, 3 propext/Quot.sound; none with Classical.choice or unauthorized axioms in Wasm1. Standard Lean kernel, library, tactic implementation and CI bootstrap trust boundary remains; namespace audit not independent checker or whole imported library audit.

| Theorem | Reported axioms |
|---|---|
| runs_sound | propext |
| runs_complete | propext |
| runs_total | propext |
| runs_deterministic | propext |
| behavior_defined | propext |
| terminal_traps | propext |
| normal_returns | propext |
| word_roundtrip | none |
| word_roundtrip_reverse | none |
| word_rep_decodes | none |
| word_coverage | none |
| bool_roundtrip | none |
| bool_rep_decodes | none |
| bool_coverage | none |
| unit_coverage | none |
| unit_rep_decodes | none |
| add_bridge | none |
| sub_bridge | propext, Quot.sound |
| eq_bridge | propext |
| lt_bridge | none |
| not_bridge | none |
| condition_bridge | none |
| host_word_accept | propext |
| host_word_reject | propext |
| max_add_wrap | none |
| zero_sub_wrap | none |
| unsigned_high_bit | none |
| noncanonical_condition | none |
| noncanonical_bool_rejected | none |
| host_high_rejected | none |
| branch_nonzero | propext |
| branch_zero | propext |
| sub_operand_order | propext |
| sub_signed_mod | propext, Quot.sound |
| bool_decode_sound | propext |
| bool_decode_reject | propext |
| host_word_accept_sound | propext |
| local_get_correct | propext |
| local_set_here | propext, Quot.sound |
| local_set_other | propext |
| local_set_pops | propext |
| if_zero_preserves_prefix | propext |
| if_one_preserves_prefix | propext |
| if_zero_selected_locals | propext |
| if_one_selected_locals | propext |

## Mathematical and operational scope

Independent Nat/Fin representation of i32 bit patterns and mathematical arithmetic, no reference to Core.eval. Addition/subtraction reduce modulo 2^32. sub_signed_mod proves the natural nonnegative subtraction formula agrees with signed mathematical difference modulo 2^32 on all inputs. Core Word bridges are all-input equations using BitVec results. Comparisons eq and lt_u produce 0/1, eqz implements Boolean negation only on canonical representation. Branch uses any nonzero, not Boolean-only test; condition_bridge for canonical inputs. Word representation has encode/decode round trips and coverage, Bool has restricted target admission, decoder soundness and rejection for every noncanonical value, Unit is empty result stack. Word host admission accepts exactly in-range Nat classification; signed/fractional/nonfinite/string etc are rejected by external probe guard, not classified by Lean. JS API's signed i32 output and ToInt32 input are external host assumptions, not a verified wrapper.

Instr and Code intrinsically indexed by stack height; all operands i32. Fin n local indices, binary operand order, mutable local.set changes exactly one slot and pops, const/get/drop, eq/lt_u/eqz/add/sub. Seq composes; ifZero/ifOne isolate an empty block operand segment, return zero/one value and propagate only selected arm locals. Both block forms preserve the caller's residual stack. Runs is a separate finite derivation relation with selected-arm premises. Soundness/completeness against exec, totality, determinism and returned-defined behavior are checked for every admitted Code and State. This is a finite restricted big-step model, not a proof that a full Wasm engine executes its textual/binary artifacts this way. Locals initialized by caller; valid instantiation, engine/host behavior and resource limits are preconditions.

Terminal unreachable after a safe prefix is modeled as error, distinct from stuck/undefined, invalid module or exhaustion. The prefix is pure private state and its effects unobservable on trap. No general stack-polymorphic validation or nested trapping semantics; admitted portable Code excludes unreachable, division and all other potentially trapping instructions, explicit return, arbitrary control labels, loops, calls, memory, globals, tables, floats, SIMD, imports and effects. No full spec fidelity or arbitrary validation theorem. No Core-to-Wasm AST translation, source or binary parser/printer theorem or production code.

## Actual runtime conformance (finite testing only)

tests/wasm1/scalar_probe.mjs constructs independent handwritten binary opcode fixtures (not an emitter) and validates/instantiates using actual WebAssembly.Module/Instance. 11 boundary values squared = 121 pairs plus 512 seeded pseudorandom pairs = 633 pairs per mode. BigInt independent oracle. Per pair: add, sub, eq, lt_u, eqz, nonzero branch, local.set/get, Unit no result, ifZero local effect with preserved prefix, ifOne preserved prefix/subtraction order. Ten scalar assertions per pair (6,330 per mode); additional controls: signed host high bit; 11 invalid host values; direct and selected-arm trap RuntimeError; nonselected trap arm returns; five invalid modules (underflow, nonexistent local, branch result mismatch, wrong result arity, branch access below block boundary) rejected by validate and CompileError.

| Runtime (Node v24.22.3, V8 13.6.233.17-node.63) | Pairs | Result |
|---|---:|---|
| default | 633 | PASS |
| --liftoff-only | 633 | PASS |
| --no-liftoff | 633 | PASS |

1,899 pair/mode executions, 18,990 per-pair scalar assertions, same 633 pairs each mode, repeats possible. Not independent engines, official testsuite, Lean executable differential or full spec conformance. Four prior C11 configurations 593 pairs each; two prior ES2025 modes 633 each. Actual runner versions observed, not pinned runtime binaries.

## Gate review

| Requirement | Evidence |
|---|---|
| Prior approval and exact CI | T5b approval and runs above |
| Normative pinned spec and independent semantics | T5C-RESEARCH.md, Wasm1.lean; 2019 W3C Core 1.0, JS API 1.0 host mapping |
| Existing formalizations, reuse and licensing | WasmCert Isabelle/Rocq, Talos, WasmLean, intrinsically typed Lean interpreter, KWasm, spec/test repo; inspected upstream revisions/licenses where available; no adopted dependency |
| All-input primitive/value correspondence | add/sub/eq/lt/not/condition bridges, sub_signed_mod, coverage/decoding/admission |
| Typed stack/locals, control, finite execution | Instr/Code/Runs, totality/determinism, local and block prefix invariants |
| Traps and unsupported features | terminal_traps, normal_returns, excluded trapping ops, runtime errors vs invalid modules; no full trap propagation |
| Adversarial boundaries | seven Lean check_failure fixtures, closed edge lemmas and runtime controls |
| Real runtime tests | 633 pairs in three modes, negative tests, prior regressions |
| Implementation exact-head CI and audit | 47980116691, 47980122748, inventory above |
| Protected baseline | exact legacy/main and diff, previous sources unchanged |
| Final reviewed head | verify final documentation commit CI before requesting owner approval |
| Owner approval | pending; T6 separately authorized only |

The declared T5c scope is limited to independent, restricted faithful scalar instruction semantics and proved bridges. No later gate is completed by this work.
