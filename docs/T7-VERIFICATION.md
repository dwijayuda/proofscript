# T7 verification — exact canonical artifacts and independent replay

Owner approved T6 at 9f5967e956d186d39732c4e97c53f59f6d078ca3, final push 47982556152 and PR 47982563350 passed. T7 only. Review-head readiness is conditional on final exact push and PR CI and preservation. T8 and production implementation not authorized.

## Actual implementation evidence

- 3a3f5650e6bc6db491d5496f19ee4a8b1287b27b records T6 approval. Initial candidates ab39c2a58d51d6e7b83373b27b1866da4250c146, 4d5ff8e3eebc94f6a0d722bb17ef431791702925, 9357bf9ffc8a73e0cba91f576ffb097cc442be84, 463f691691d498495f955a79715c3d9da03f31cf and 135228ef7724b05dcd1256e1362b3a298d895b75 had failed build attempts: reserved identifiers section/meta, natural-number section length commutation and incorrect Bool lemma invocation. Fixed without changing previous modules or weakening requirements. No first-attempt success claimed.
- b565e875f42899103dc200482e293b3a7c2ed4b2: [exact push 47984134459](https://github.com/dwijayuda/proofscript/actions/runs/47984134459), job 147200291179 success. Logs inspected: 22 clean build jobs, all defining-module audits, negative axiom control and prior runtime regressions; 18 canonical files/manifest pairs, independent replay and six Wasm grammar/semantic proofs, 18 mutations, 39,879 emitted-file scalar comparisons, uploaded artifact 16133991723.
- Strengthened implementation 0c4d1cd235a27b4fd3508a3dcf080bb16e1ad6b0: [PR integration 47984398626](https://github.com/dwijayuda/proofscript/actions/runs/47984398626), job 147201176379 success. Logs inspected: 22 clean build jobs, nine defining-module audits, isolated negative axiom control and prior C11/ES2025/Wasm/T6 tests passed. 37 new named theory theorems, 380 cumulative; 106 named Artifact declarations printed, 2373 namespace declarations audited in defining-module sweep including imported/generated declarations, not 2373 new theorems. T7 emitted-file replay and all 19 mutations and runtime modes passed. PR artifact 16133663095 binds synthetic merge checkout, not necessarily the branch head. Strengthened exact push [47984390223](https://github.com/dwijayuda/proofscript/actions/runs/47984390223) passed. Final reviewed head exact CI still required.
- Main c4a4004f7057905230c239290c43593326825363 and legacy tree 50298d9793c67156fca6b1521d069d8e2a0097d3 preserved. Compare T6 approval to strengthened implementation: all eight previous theory files, previous test fixtures, pinned lean-toolchain and lakefile unchanged. Root module import and audit whitelist extended; workflow checkout now fetches full history for exact baseline byte comparison, prior gates retained. New CI emission/replay/test and artifact upload step. No new packages. Lean 4.36.0 actual GitHub Actions checks, no local Lean installation claimed.

## Theorem-level inventory (actual strengthened PR output)

37 named Artifact theorems: 11 propext only, 4 propext/Quot.sound, 22 propext/Classical.choice/Quot.sound; no unauthorized axioms detected. The namespace-wide audit and isolated unauthorized-axiom control are retained. The generated inc_exact_property proof also reports the three permitted axioms. The source inventory counts theory modules only, not temporary replay declarations.

| Theorem | Reported axioms |
|---|---|
| uleb_grammar | propext, Quot.sound |
| sleb_grammar | propext, Classical.choice, Quot.sound |
| u32_grammar_unique | propext, Quot.sound |
| instr_grammar | propext, Classical.choice, Quot.sound |
| code_grammar | propext, Classical.choice, Quot.sound |
| section_grammar | propext, Quot.sound |
| module_grammar | propext, Classical.choice, Quot.sound |
| check_bytes_sound | propext, Classical.choice, Quot.sound |
| check_bytes_complete | propext, Classical.choice, Quot.sound |
| wasm_checked_grammar | propext, Classical.choice, Quot.sound |
| target_norm_iff | propext, Quot.sound |
| c_parser_conditional | propext, Classical.choice, Quot.sound |
| js_parser_conditional | propext, Classical.choice, Quot.sound |
| unit_corresponds | propext |
| nested_corresponds | propext |
| bundle_sound | propext, Classical.choice, Quot.sound |
| bundle_complete | propext, Classical.choice, Quot.sound |
| bundle_wasm_grammar | propext, Classical.choice, Quot.sound |
| wasm_bundle_end_to_end | propext, Classical.choice, Quot.sound |
| c_bundle_end_to_end | propext, Classical.choice, Quot.sound |
| js_bundle_end_to_end | propext, Classical.choice, Quot.sound |
| bytes_mutation_rejected | propext, Classical.choice, Quot.sound |
| manifest_mutation_rejected | propext, Classical.choice, Quot.sound |
| wrong_source_manifest_rejected | propext |
| appended_byte_rejected | propext |
| inc_wasm_canonical | propext |
| inc_wasm_property | propext, Classical.choice, Quot.sound |
| c_expr_grammar | propext |
| c_body_grammar | propext |
| c_file_grammar | propext |
| c_bundle_text_grammar | propext, Classical.choice, Quot.sound |
| c_bundle_text_end_to_end | propext, Classical.choice, Quot.sound |
| j_expr_grammar | propext |
| j_body_grammar | propext |
| j_file_grammar | propext |
| j_bundle_text_grammar | propext, Classical.choice, Quot.sound |
| j_bundle_text_end_to_end | propext, Classical.choice, Quot.sound |

## Exact artifact contracts and proof scope

- Generic C11/ES2025 structural printers and Wasm1 binary encoder consume actual T6 target ASTs for every approved Core constructor, not source evaluator results. C/JS expressions fully parenthesized, explicit cast/normalization, typed literals and fresh deterministic lexical names. One exported function ps_run. C ABI fixed uint32_t unsigned int/int32 via compile-time checks; C Unit zero sentinel; JS Number/Boolean/null; Wasm i32 canonical values with Unit zero input and no result. C uses standard headers, no target helper source; native harness flag explicitly recorded. Wasm one function, no imports, no extra locals, no other sections. Size/profile guard refuses Wasm modules exceeding u32 lengths or result arity.
- Independent declarative U32Grammar/S32Grammar formalize five-byte LEB128 digit bounds and reconstruction including unused sign bits; uleb_grammar/sleb_grammar prove membership for all 32-bit values; u32_grammar_unique proves uniqueness for unsigned encoding. InstrGrammar, CodeGrammar, SectionGrammar and ModuleGrammar describe restricted opcode structure, local indices, block types, sequence, length fields and module framing. module_grammar and wasm_checked_grammar prove membership for accepted bytes. Nonminimal five-byte integers explicitly allowed by pinned W3C Core 1.0 grammar. No full binary parser or uniqueness theorem for all decoded ASTs; seq association is not encoded. The certificate selects the typed AST; membership is a checked derivation, not merely equality to a printer. Human review connects formalized grammar clauses to normative specification.
- Declarative CExprGrammar/CBodyGrammar/CFileGrammar and JExprGrammar/JBodyGrammar/JFileGrammar are separate from recursive printers and prove canonical restricted text membership. They share primitive name/numeral spelling and header/parameter construction. Their membership proofs do not prove arbitrary normative parsing, preprocessing, lexical/name resolution or type elaboration. c_parser_conditional/js_parser_conditional and c_bundle_end_to_end/js_bundle_end_to_end expose the exact external parser-agreement premise. GCC/Clang/Node parsing/compilation are not mechanically related to our AST models; real execution is finite corroboration only.
- Closed SourceSpec registry binds actual Lean function, input encoder, Core term and kernel-checked Corresponds proof, with source identity/theorem/helper names. Six fixtures inc, update, below, allowed, unit, nested; first four are unchanged T4 declarations, latter two independent T7 source declarations with checked correspondence, including Unit input/result and nested bind/branch/word equality/negation. artifact and bundleBytes select canonical target AST and bytes; checkBytes verifies fit plus exact equality, checkBundle additionally checks exact canonical manifest bytes. Soundness and completeness for canonical artifacts, and universally rejected changed bytes/metadata. No assumption that a hash collision proves equality.
- wasm_bundle_end_to_end, c_bundle_text_end_to_end and j_bundle_text_end_to_end compose checked grammar membership with T6 all-modeled-run normalized semantics and actual named source certificate. For every input and observation, the certificate-indexed canonical grammar behavior iff returned original Lean source value. This gives nonempty singleton behavior; strict internal modeled artifact theorem, not a proof of independent arbitrary parsing or execution on physical runtimes. Wasm has direct restricted binary grammar derivation without external parser hypothesis in the theorem. Textual canonical model proof likewise derives grammar membership; native external C/JS parse agreement explicitly conditional. inc_wasm_property specializes to original sourceInc x = x+1; replay proves that theorem on literal observed bytes.
- Manifest fixes profile, exact source/theorem/helper names, signature and canonical representations, target/flags, ABI, assumptions and pinned T6 closure paths/blob IDs. Independent Python adapter compares actual contents of every prior theory file and toolchain/lakefile byte-for-byte with approved baseline Git objects; no hash equality substituted for semantic proof. revision.txt binds the actual reviewed checkout revision plus blob IDs and exact byte comparison for Artifact module, root import, replay/test scripts and harnesses. New registry/source definitions thus tied to trusted checkout without impossible self-referential commit hash. Git DB/checker/file-to-literal adapter and exact reviewer-selected checkout are explicit TCB. No signature or authenticity of arbitrary Git objects claimed.

## Actual independent replay and mutations

tests/t7/Emit.lean writes 18 artifact files and 18 manifests. scripts/replay_t7.py is separate process and does not run emitter or import proof text from bundle. It reads actual bytes, converts only numeric byte lists into freshly generated Lean proof source, checks closed checkBundle equality by kernel decide, derives grammar and semantic theorems for all 18 artifacts and inc_exact_property for actual Wasm bytes. Repeats positive replay after restoring all mutations. Published Replay.lean is an evidence snapshot, ignored during fresh replay. Independent means independent process/observed-file checker, not an independent implementation of Lean kernel or canonical printer.

19 mutation cases observed rejected: 6 append/truncate (each target); 3 changed arithmetic operators (each target); 7 manifest changes (source ID, theorem ID, helper list, flags, ABI, assumptions, approved baseline); 1 swap complete valid bundle to wrong requested source; 1 actual helper source file changed; 1 reviewed revision envelope changed. The first 17 are kernel-checked false results, not merely a failing process; last two exact byte comparisons in trusted host checker. No general noncanonical semantic equivalence validator or arbitrary proof admission.

## Actual runtime conformance of emitted bytes

Six generated functions, seven results per input pair (allowed both Boolean cases). 121 boundary pairs + 512 pseudorandom pairs, 633 each mode. Independent Python integer oracle. C actual files compiled with GCC/Clang at -O0/-O2 and harness export renaming; JS actual module import; Wasm actual file validation/instantiation and signed return normalization. Canonical host inputs, Unit results and Bool types checked as applicable. Prior regressions also green.

| Mode | Pairs | Results | Outcome |
|---|---:|---:|---|
| GCC -O0 | 633 | 4431 | PASS |
| GCC -O2 | 633 | 4431 | PASS |
| Clang -O0 | 633 | 4431 | PASS |
| Clang -O2 | 633 | 4431 | PASS |
| JS default | 633 | 4431 | PASS |
| JS --jitless | 633 | 4431 | PASS |
| Wasm default | 633 | 4431 | PASS |
| Wasm --liftoff-only | 633 | 4431 | PASS |
| Wasm --no-liftoff | 633 | 4431 | PASS |
| Total | 5697 pair/config rows | 39879 | PASS |

Same inputs across modes, same V8 engine for JS and Wasm modes, not independent engines. GCC/Clang, Node, native compilation, preprocessing, standard headers, runtime/harness and host classification remain trust assumptions, not machine-checked source-byte-to-native theorem. No general execution/time/resource theorem. Exact check does not imply file immutability after replay. No verified general parser, arbitrary artifact validator, cryptographic signature or production CLI. Restricted canonical grammar and semantics only.

## Gate review

| Requirement | Evidence |
|---|---|
| Previous approvals | Ledger and exact T6 CI |
| Research and explicit TCB | T7-RESEARCH.md and scope above |
| Canonical C/JS/Wasm artifact paths | printers/encoder, text/binary grammar theorems, canonical byte checks |
| At least one exact end-to-end artifact theorem | inc_exact_property replay on actual Wasm file; all 18 modeled grammar + semantic proofs |
| External parser conditional coverage explicit | c/js_bundle_end_to_end hypotheses; no general parser/native claim |
| Bind source identity/AST/closure/flags/ABI/assumptions | typed registry and exact manifests, baseline and reviewed revision lock |
| Independent certificate replay | fresh kernel proofs from observed file bytes, no supplied proof imported |
| Altered artifact/manifest/helper/identity rejected | 19 mutation cases |
| Actual target files built/run | 39,879 results on exact emitted files, 9 modes |
| Exact implementation checks | above; final review-head push/PR required before approval |
| Protected baseline and prior tests | main/legacy exact, prior files unchanged |
| Owner approval | pending; T8 separately authorized only |

## Reproduction

On trusted exact review checkout with full Git history, pinned Lean and standard GCC/Clang/Node toolchains: lake update; lake build; python3 scripts/check_t7.py. For downloaded CI artifact at matching reviewed revision: lake build; python3 scripts/replay_t7.py <bundle-directory>. This independently checks source closure/revision and reconstructs proofs, including actual observed bytes. Run artifact expires according to GitHub retention policy; no promise of indefinite availability. No new toolchain package or production emitter framework. T8 remains unauthorized.
