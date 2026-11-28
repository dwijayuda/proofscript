# Checked proof evidence

[AXIOMS.txt](AXIOMS.txt) records the transitive dependencies of every named,
non-internal theorem in the canonical Lean modules and CLI, including
Lean-generated equation and injectivity lemmas. The named theorem count is
an audit denominator, not a measure of language or specification coverage.
[Test-time audit](../../tests/Audit.lean) rejects dependencies outside
`propext`, `Classical.choice` and `Quot.sound` in those proofs.

| Lean statement | Scope |
|---|---|
| `token_roundtrip` | Printed typed tokens round-trip with valid literals and sufficient parser fuel. |
| `inferred_literals_valid`, `inferred_boolean_bit` | Inferred expressions have in-range literals. Boolean expressions evaluate to 0 or 1. |
| `accepted_source_is_canonical`, `accepted_source_typechecks` | Successful reconstruction binds the actual source text to its canonical rendering and an inferred type. |
| `compile_correct` | Lowering preserves the IR result in the modeled stack machine for any continuation and initial stack, including selected-arm execution. |
| `decode_block_roundtrip`, `decode_stream_roundtrip` | The CLI's instruction decoder reconstructs valid encoded instructions, including nested branch arms and their delimiters. |
| `decoded_compilation_correct` | Decoded instruction bytes execute to the IR result in the Lean model. |
| `python_model_correct`, `rust_model_correct`, `js_model_correct` | Independent word or integer models of arithmetic, comparisons and branch selection agree with IR evaluation on the stated domain. |
| `NativePrimitives.accepted_js_preserves`, `NativePrimitives.accepted_php_preserves` | Parsed scalar source preserves word evaluation under the separately defined integer primitive models. The proof checks binary64 exactness for word addition, ECMAScript coercions, signed Zend product range and low-word masking. |
| `Scope.eval_substitute`, `Scope.lower_program_correct`, `Scope.accepted_program_executes` | Pure lexical bindings and acyclic helper calls normalize to the canonical IR. The source evaluator uses lexical value environments and earlier function closures. |
| `Scope.runSteps_refines` | Every successful unrolling of a statically bounded loop agrees with the corresponding iteration of its source-model step function. |
| `Extract.definition_correct` | A kernel proof equating a UInt32 definition to the word model of its extracted IR implies equality with the IR evaluator on all inputs. The extractor checks this equality before writing source. |
| `Certificate.optimize_correct` | Eliding addition by zero and multiplication by one preserves evaluation in the canonical IR model. The performance profile independently checks that relation’s exact candidate and both artifacts. |
| `source_text_roundtrip` | Complete header, decimal lexer, expression parser and footer round-trip for all scalar templates within the documented type, depth and length bounds. |
| `compiled_stack_effect`, `decoded_bytes_roundtrip` | A compiled function leaves exactly one result. The actual ByteArray converts losslessly to framed bytes and decodes to the compiled instructions. |
| `WasmSpec.execution_deterministic`, `WasmSpec.compiled_bytes_result` | The independent project-local Wasm instruction relation has a unique result and emitted modules execute to the canonical scalar value under the stated framing bounds. |
| `WasmSpec.extracted_definition_executes`, `WasmSpec.extracted_definition_result` | The Lean kernel equality for an extracted definition determines execution of its emitted bytes in that relation. |
| `Scope.program_roundtrip`, `Scope.parsed_program_binds_text` | Complete round-trips for scoped source within the explicit depth, helper-count and source-length limits. |
| `Frames.framed_bytes_preserve` | Scoped normalization, real function frames, lexical local slots and bounded unrolling agree under the validated byte-framing conditions. |
| `MemorySpec.cell_preserves_word`, `Frames.checked_pair_traps` | The fixed little-endian cells preserve in-range i32 words, with an explicit trap for an out-of-range checked pair index. |
| `Certified.checked_extraction_executes` | The direct Wasm command checks the bound and local-model theorem before emitting bytes. |
| `ProofScript.Talos.verifies` and example `artifactExecution` | The independent checker proves that the exact scalar arithmetic binary passes Talos validation, initializes the stated ABI and has a unique terminating result for every input in Talos small-step semantics. The artifact theorem binds that result to the original elaborated Lean definition. [Proof evidence](../external-proof/lean-scaled.json) |
| `canonical_identity` | Reconstructing identical IR yields identical canonical Wasm. |

Two generated Lean examples have additional algorithm theorems. The
[packing proof](packed-sort/Proof.lean) establishes sorted UInt16
packing without overflow. The [budget proof](budget-approval/Proof.lean)
establishes the exact approval predicate for the emitted function.

The executable module decoder checks exact framing and both operand-stack
branches. Independent native semantics and independent execution for
Wasm branches, function frames and memory remain open. The comparison
reports and runtime tests provide empirical evidence. [Comparison reports](README.md)
