# Independent scalar Wasm verification

`Artifact.lean` verifies the actual module bytes against the arithmetic
fragment of the WebAssembly Core binary format. Its decoder accepts one
`calc(i32,i32)->i32` export, no imports or declared locals, and only
`local.get 0`, `local.get 1`, five-byte signed-LEB `i32.const`, `i32.add`
and `i32.mul`. The type, function and export sections have a fixed byte
layout. The code section and function body must each consume exactly their
declared size. See the pinned Core specification for [binary modules](https://github.com/WebAssembly/spec/blob/d910f03bd6d6477656fc5070b5098e8f909305d3/document/core/binary/modules.rst),
[numeric encodings](https://github.com/WebAssembly/spec/blob/d910f03bd6d6477656fc5070b5098e8f909305d3/document/core/binary/values.rst)
and [instruction encodings](https://github.com/WebAssembly/spec/blob/d910f03bd6d6477656fc5070b5098e8f909305d3/document/core/binary/instructions.rst).

The `Verifies` theorem for a given artifact establishes successful exact
byte decoding, the independent Talos module validator's acceptance, export
resolution, initialization with the two i32 arguments and termination with
the result of the elaborated Lean definition for every input. It uses the
Talos small-step relation and its determinism theorem to rule out other
terminal outcomes. The kernel checks the correspondence symbolically.
The decoder follows the finite binary subset documented above. Talos
provides validation and execution semantics for the resulting module.

The normal compiler and its canonical Wasm writer use Lean 4.19.0. This
separate checker rebuilds the required modules from pinned Talos sources
with Lean 4.36.0. ProofScript distributes its own checker source and proof
evidence. The upstream dependency is AGPLv3 licensed. [Talos source](https://github.com/cajal-technologies/talos/tree/33d92eb2ce0c90786dfc58ee9e590e3c74079024)

Run these commands from `canonical-mvp` to reproduce the committed evidence.

```sh
elan toolchain install leanprover/lean4:v4.36.0
elan run leanprover/lean4:v4.36.0 python3 talos-bridge/check.py --check
```

To verify a custom artifact, supply trusted Lean source and the name of a
safe transparent `UInt32 → UInt32 → UInt32` definition.

```sh
elan run leanprover/lean4:v4.36.0 python3 talos-bridge/check.py \
  --source examples/LeanScaled.lean \
  --wasm examples/generated/lean-scaled/direct.wasm --definition scaled
```

The checker rejects instructions outside its grammar, malformed framing,
validation failures and definitions whose symbolic equality cannot be
established. It records source, Wasm and checker hashes and the audited
kernel theorem. Run the checker to verify an artifact. Its JSON output is
an unsigned record of that run. Engine conformance and a host that passes
and receives the stated i32 bit patterns remain deployment assumptions.
The shipped example includes the [source](../examples/LeanScaled.lean),
[binary](../examples/generated/lean-scaled/direct.wasm) and
[independent evidence](../examples/external-proof/lean-scaled.json).
