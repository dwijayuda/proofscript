# Canonical ProofScript

Canonical ProofScript v1.0 covers a narrow certified Wasm profile for
pure two-input `UInt32` arithmetic extracted from Lean. The
[release notes](RELEASE_NOTES_V1.md) define the certified instructions,
host assumptions and evidence. Native adapters, conditional and framed
Wasm, memory and loops retain their model-level evidence. Ready-made
sources and binaries are in [generated examples](examples/generated/README.md).

See [architecture](../docs/CANONICAL_LEAN_WASM_ARCHITECTURE.md) and the [Wasm witness soundness decision](../docs/WASM_WITNESS_SOUNDNESS.md). Canonical byte identity is not native-runtime equivalence; independent semantic bridges and explicit runtime/host assumptions are required.

A dependency-light Lean 4/Lake proof of concept, deliberately isolated from legacy PSC.
The original P0 slice has two UInt32 inputs x,y, literals, addition and multiplication modulo 2^32. Input text must be canonical and newline-terminated. See the later development slices for the restricted ProofScript grammar and elaborated Lean extraction. The generated Lean source is an executable Nat-modulo model; the source theorem in Canonical.lean refers to the explicit IR. Generated Rust, Python and JS require inputs in [0,2^32-1], normal language runtime and unmodified helpers (including JS Math.imul). Wasm uses i32 bit patterns; callers decode result unsigned. The generated Lean function agrees with that domain only; its raw x/y arguments are not normalized at entry.

```sh
cd canonical-mvp
lake build
lake exe canonical build examples/calc.ps out
lake exe canonical verify python out/calc.py examples/calc.ps out/python.wasm
cmp out/reference.wasm out/python.wasm
python3 tests/smoke.py
```

Requirements: pinned Lean via elan, Python 3, Node and rustc for tests. No external compiler is used to reconstruct canonical Wasm; rustc and runtime tools only provide independent empirical checks.

## Historical development slices

### Initial evidence ledger
- Implemented: IR evaluator, abstract stack compiler, restricted source parser/printer, canonical wrapper checking, Wasm byte writer and CLI.
- Theorem source: abstract stack compilation correctness, closed execution corollary, conditional canonical binary identity. These theorem declarations must pass Lean CI before reporting them as checked. No sorry intended.
- Test source: reconstruction/byte equality for four outputs, negative mutation tests, runtime checks and high-bit literal test.
- OPEN: general parser/printer round-trip theorem; formal target-language semantics and bridges; Lean-term extraction; formal Wasm decoder/encoder and official operational-semantics correspondence; certificate provenance; actual runtime/compiler correctness.
- Claim ceiling: experimental source and test implementation, NOT certified transpilation. Local Lean build was unavailable during initial authoring. See CI for actual execution evidence.

## v0.2: arithmetic semantic models and ready-made examples
See [examples/generated](examples/generated/README.md) for source code, actual Wasm binaries and comparison JSON. Reproduce snapshots with `python3 tests/generate_examples.py`; CI runs `--check` and rejects any byte drift. See [Canonical/Semantics.lean](Canonical/Semantics.lean) for the Python Nat, Rust BitVec and JS word-operation model theorems. These concern explicit abstract models, not a formalization of full native language or runtime semantics. The general text parser/printer round-trip, official Wasm semantics and Lean-term extraction remain open. CI is the authority for proof-checking and executable results.

## v0.3: verified token grammar and independent binary inspection
The real source parser now consumes the typed grammar in [Canonical/Grammar.lean](Canonical/Grammar.lean). Its theorem covers all expressions with valid literals and adequate parser fuel, at the token level; the string lexer and wrapper completeness remain open. [Canonical/Binary.lean](Canonical/Binary.lean) independently decodes the emitted canonical instruction bytes, proves instruction-stream round-trip and combines it with abstract stack preservation. The strict module decoder checks the real module bytes and executes the modeled instructions; complete official Wasm module semantics and binary framing proofs remain open. Inspect a committed example with `lake exe canonical inspect examples/generated/calc/reference.wasm 42 7` (expected 91). See [proof overview](examples/generated/PROOFS.md).

## v0.4: nine source targets, one canonical backend
Adds TypeScript, PHP (64-bit), C11 (uint32_t/uint64_t), Go and Lua 5.4 (64-bit integers). The same restricted expression grammar, re-render check and Wasm backend are used; no additional general-purpose compiler is part of the canonical pipeline. [Canonical/MoreTargets.lean](Canonical/MoreTargets.lean) states word-model correspondence and PHP signed-representative bounds/residue lemmas. PHP converts to signed 32-bit representatives before multiplying to avoid integer-to-float promotion; Lua masks the low 32 bits after 64-bit wrapping. These are scoped arithmetic-model proofs, not verified native runtimes or complete language semantic bridges. See [all generated snapshots](examples/generated/README.md). CI independently executes all eight non-Lean native targets and Wasm; Lean source is elaborated. Example regeneration additionally requires tsc, PHP 8 on a 64-bit build, C11 compiler, Go, and Lua 5.4 with 64-bit integers.


## v0.5 development slice

The canonical grammar adds Boolean values `0` and `1`, word equality
`eqw(a,b)`, unsigned word comparison `ltw(a,b)`, and lazy
`ite(condition,yes,no)`. Bare Boolean literals are distinct from word
literals `lit(0)` and `lit(1)`. Arithmetic and comparisons require word
operands. The condition must be Boolean and both arms must have the same
inferred type, including arms that will never execute. An exported Boolean
uses the existing `(i32,i32) -> i32` ABI and returns 0 or 1. An expression
`ite(p,q,0)` implements short-circuit conjunction on Boolean operands.
`ite(p,1,q)` implements short-circuit disjunction.

All nine adapters read actual target source and use native lazy control
flow. Wasm lowers conditionals to structured `if (result i32)` with
separate arm decoding. The byte and semantics proofs cover the explicit
Lean models in the [evidence ledger](examples/generated/PROOFS.md).
[Generated examples](examples/generated/README.md) include sources,
executable binaries, hex and independently calculated expected outputs.
Release gates and open obligations are tracked in [release status](RELEASE_STATUS.md).


## v0.6 development slice

The ProofScript adapter accepts sequential helper definitions
`def f0(x,y) = ...`, `def f1(x,y) = ...`, followed by `def calc(x,y) = ...`.
A call `call(0,a,b)` passes two word operands to `f0`. Helper bodies can
reference only earlier helpers, so self-calls, forward calls and cycles
are rejected. Return types are inferred. All definitions are checked,
including unused ones.

`let(value,body)` creates an immutable lexical binding. In its body,
`var(0)` refers to that binding, `var(1)` to the next outer binding, and
so on. Arguments `x,y` refer to the current function's parameters. A
binding's scope excludes its initializer. Ill-typed and out-of-scope
references are rejected before reduction. The adapter limits inputs to
32 helpers, a source parse depth of 128, and normalized expressions with
at most 512 nodes and depth 64.

[Scope.lean](Canonical/Scope.lean) proves substitution and the
correspondence between source evaluation with lexical environments and
normalized lowering. Normalization is sound for this pure, total slice.
Native outputs and the shared Wasm backend receive the normalized IR;
the module still has one exported function at index 0. The framed
Wasm profile preserves helpers and lexical locals through the same
deterministic module encoder. See [Framed Wasm](#framed-wasm).


## v0.7 development slice

`pairAt(index,first,second,fallback)` reads an immutable two-cell scalar
array. Index 0 selects the first cell, index 1 selects the second, and
every other UInt32 selects the fallback. The result arms have a common
type and are lazy. Scalar expression slots implement this layout, so the
emitted module has no linear-memory section. Out-of-bounds reads return
the explicit fallback.

`repeat(count,initial,body)` performs exactly `count` iterations for a
literal count between 0 and 16. The body sees the accumulator at
`var(0)` and the zero-based word counter at `var(1)`. Each iteration
preserves the accumulator type. The zero-step form also checks the body.
The normalization bound still applies. `Scope.runSteps_refines` proves
that each checked expansion preserves the corresponding source-model
iteration. The existing scope and stack theorems apply to the result.

The generated examples include [last-match search](examples/generated/pair-search)
[bounded aggregation](examples/generated/bounded-sum),
[packed two-element sorting](examples/generated/packed-sort), and
[budget approval](examples/generated/budget-approval). The sorting and
budget examples include Lean proofs for the emitted definitions.
The framed profile implements a private bounded memory layout and guard traps. Literal-count loops use verified unrolling.


## v0.8 development slice

`import Canonical.Extract` adds a Lean command that reads a definition's
kernel-elaborated body. It accepts transparent, computable, safe
definitions of type `UInt32 → UInt32 → UInt32` using the parameters,
in-range literals, UInt32 addition and multiplication, and typed
UInt32 let bindings. The recognized built-ins use the pinned upstream
instances. Opaque and noncomputable definitions, other operations and
unapproved axiom dependencies are rejected.

```lean
#proofscript_extract scaled as extractedCorrect to "scaled.ps"
```

The command checks a theorem equating the original definition to the
word model of the actual IR before emitting `.ps`. The
`Extract.definition_correct` theorem relates that equality to
canonical IR evaluation for every pair of UInt32 inputs. The permitted
upstream dependency for this extraction slice is `propext`.
See the [checked extraction example](examples/generated/lean-scaled).
Branch extraction, helper dependency unfolding and Lean/Wasm engine
runtime correspondence remain open.


## v0.9 development slice

Artifact attestations recompute SHA-256 over the exact ProofScript
reference, candidate source, both supplied Wasm files and the canonical
compiler specification files. The CLI reparses both sources, checks the
selected IR relationship, recompiles both Wasm artifacts and checks
module decoding. It derives model proof dependencies from Lean's build
environment. The verifier recomputes the entire document before
comparing it to the supplied manifest. GNU `sha256sum` hashes the byte
buffers already used by validation.

```sh
lake exe canonical attest model js source.ps calc.mjs reference.wasm js.wasm . manifest.json
lake exe canonical check-attestation model js source.ps calc.mjs reference.wasm js.wasm . manifest.json
```

| Profile | Scope |
|---|---|
| `model` | Identical canonical IR and Wasm, with Lean model proof dependencies. |
| `compatible` | Identical canonical artifacts, with an identity-only assurance field. |
| `performance` | Exact IR from the checked neutral-operation optimizer, with each Wasm bound to its own IR. |

Use `build-performance` to produce normalized candidate source and Wasm.
It emits `normalized.ps` for ordinary candidate validation. The Lean
optimizer theorem covers elimination of addition by zero and
multiplication by one. The performance manifest records possible code
and IR differences. Local runtime and size measurements remain empirical
evidence. All manifests are unsigned, and their assumptions identify
the trusted toolchain and digest implementation. They carry no release
certification.

See the [model and compatible attestations](examples/generated/unsigned-select)
and the [performance comparison](examples/generated/optimized-calc).

## Source, byte and model verification

[SourceProof.lean](Canonical/SourceProof.lean) proves that the actual
scalar text parser consumes every emitted, well-typed template within
the documented depth and input length limits. It proves decimal digit
scanning and printing, expression parsing, and complete header/footer
handling for every scalar adapter.

[Framing.lean](Canonical/Framing.lean) proves round-trip through the
module's actual length fields, instruction stream and ByteArray.
[WasmSpec.lean](Canonical/WasmSpec.lean) defines a separate deterministic
bit-vector relation for the emitted instruction fragment. It proves
that compiled bytes execute to the scalar IR result in that relation,
including the selected-arm rule for `if`. The decoder checks operand
stack shapes in both arms before evaluation. The generated extraction
example includes a theorem that the emitted bytes execute to the value
of the original Lean definition in this model.

[Release status](RELEASE_STATUS.md) records supported targets,
assumptions and the remaining release obligations.


## Framed Wasm

`lake exe canonical build-framed SOURCE.ps OUT.wasm` assigns helper
indices in declaration order, allocates lexical local slots and exports
the last function as `calc`. The CLI validates bounded local indices,
both arms of each branch and calls to earlier functions. The frame
semantics gives each call its own zero-initialized locals. The scalar
adapter pipeline retains its normalized output. Both profiles share
the instruction and module encoder.

[ScopeText.lean](Canonical/ScopeText.lean) proves the scoped text
round-trip within the source, helper-count and depth limits.
[FrameCorrectness.lean](Canonical/FrameCorrectness.lean) proves compiled
frame execution preserves the lexical source semantics. Its byte-level
theorem states explicit local, stack, instruction and section bounds.
The examples include separately executable [framed modules](examples/generated/README.md).


### Framed memory

Each framed module has one private 64 KiB page with a fixed maximum of
one page. The two little-endian 32-bit cells occupy byte offsets 0 and
4. An in-range `pairAt` or `pairGet` evaluates just the selected value,
stores it and immediately loads that cell. No raw address is exposed.
`pairAt` takes a fallback expression for other UInt32 indices.
`pairGet(index,first,second)` traps on every other index. The inspector
returns status 3 for a decoded framed execution that traps and a
different failure status for a rejected module.
See [checked pair](examples/generated/checked-pair) and the
[memory lemmas](Canonical/MemorySpec.lean).

### Direct proof-carrying scalar Wasm

Import `Canonical.Certified` in the pinned Lean environment and use
`#proofscript_wasm scaled as scaledExecutes to "scaled.wasm"`. The command
checks the original elaborated definition, infers a word result, checks the
size bound and asks the kernel to verify a theorem about the exact emitted
bytes before writing the file. The theorem uses the project-local scalar
Wasm instruction semantics. The [independent Talos checker](talos-bridge/README.md)
checks the exact bytes against the external module validator, ABI and
small-step semantics for the v1.0 arithmetic profile.
