# Canonical ProofScript v1.0.0

The certified profile checks a shipped WebAssembly artifact against the
meaning of its original elaborated Lean definition. The release includes
the binaries, readable target sources, comparison reports and proof
evidence, ready to inspect or run. [Generated examples](examples/generated/README.md)

## Certified scope

The profile covers safe, transparent `UInt32 → UInt32 → UInt32`
definitions recognized by the extraction and verification commands.
The executable subset reads two arguments and evaluates word literals,
modular addition and multiplication. The Wasm module has one
`calc(i32,i32)->i32` export and no imports, declared locals, memory or
effects. Each artifact needs its own kernel-checked theorem.

In the shipped example, the compiler extracts `scaled` (`17 * x + y`)
and checks a theorem before writing `direct.wasm`. A separate Lean
checker reads the exact bytes and proves that they decode, pass the Talos
validator, resolve the `calc` export and initialize the two arguments in
that order. For every pair of input words, Talos small-step execution
terminates with the Lean result. The theorem also rules out different
terminal outcomes in that relation. The byte decoder implements the
documented Core binary subset. Talos supplies the independent validation
and execution rules. The host must pass and receive the prescribed i32
bit patterns, and real engines must conform to the covered Wasm rules.
[Lean input](examples/LeanScaled.lean) · [Wasm binary](examples/generated/lean-scaled/direct.wasm) · [Bound proof and audit](examples/external-proof/lean-scaled.json) · [Checker](talos-bridge/README.md)

Run the shipped binary with Node.js from the `canonical-mvp` directory.

```sh
node -e 'const b=require("node:fs").readFileSync("examples/generated/lean-scaled/direct.wasm"); const m=new WebAssembly.Instance(new WebAssembly.Module(b)); console.log(m.exports.calc(42,7) >>> 0)'
```

This prints `721`. The proof verifies the full input domain independently
of the engine test. [Comparison and boundary cases](examples/generated/lean-scaled/comparison.json)

## Other supported development profiles

- **Scalar and scoped source.** Lean proves text round-trips for the
  defined grammars and limits, type preservation in the scalar pipeline,
  and evaluation preservation for the supported scope normalization.
  The framed compiler uses the same canonical instruction representation
  and module writer. Its validations and model proofs cover acyclic calls,
  lexical slots, bounded unrolling, two private little-endian scratch
  cells and the checked index trap. Independent Talos correspondence
  remains open for conditional, framed and memory artifacts.
- **Native source.** The nine restricted adapters parse the actual source
  back into the shared IR. JS and PHP have additional compositional
  proofs under pinned integer primitive models. Native execution is
  tested separately. Complete language/runtime correspondence, including
  the other target specifications and TS erasure, remains open.
- **Artifact attestations.** Model, compatible and performance attestations
  bind the actual source, Wasm and specification bytes. The performance
  profile proves the supported neutral arithmetic rewrites in the IR.
  Attestations are unsigned and carry the claims of their named profile.

[Supported feature matrix and milestone CI](RELEASE_STATUS.md) · [Lean proof ledger](examples/generated/AXIOMS.txt) · [Canonical GitHub Actions](https://github.com/dwijayuda/proofscript/actions/workflows/canonical-mvp.yml?query=branch%3Aresearch%2Fcanonical-lean-wasm-mvp)
