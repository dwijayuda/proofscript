# v0.3 proof and byte-inspection examples

All three [generated programs](README.md) retain their original committed source and Wasm bytes. No compiler installation is needed to inspect the source or comparison reports.

| Example | Mathematical input (x,y) | Expected UInt32 result |
|---|---|---:|
| [calc](calc/comparison.json) | 42,7 | 91 |
| [nested](nested/comparison.json) | 42,7 | 2009 |
| [literal](literal/comparison.json) | 42,7 | 4294967295 |

The formal statements live in [Grammar.lean](../../Canonical/Grammar.lean) and [Binary.lean](../../Canonical/Binary.lean).
- token_roundtrip: parsing printed typed tokens with adequate fuel recovers every supported expression and preserves the suffix.
- decode_literal / decode_one_roundtrip: decode canonical padded word literals and other instruction bytes.
- decode_stream_roundtrip: decode every valid instruction stream, retaining the suffix.
- decoded_compilation_correct: decoding encoded instructions and executing the modeled stack machine yields the IR result.
- decodeModule: independent executable strict canonical module parser, not yet formally related to full module encoding.

The CI tests reconstruct all committed outputs, then inspect actual bytes without access to the original expression, run 150 input/output checks across 30 binaries, and reject 12 malformed binaries. See [branch CI](https://github.com/dwijayuda/proofscript/actions?query=branch%3Aresearch%2Fcanonical-lean-wasm-mvp). The theorem claims are conditional on a successful Lean build; do not confuse these scoped proofs with official Wasm or native runtime certification.
