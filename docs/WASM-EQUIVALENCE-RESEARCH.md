# WebAssembly equivalence: rigorous evaluation

Status: research, not a guaranteed architecture.

## The original hypothesis
Compile the original Lean program and each generated source to Wasm. If resulting modules match, use equality as a witness. This is valid only with justified source-to-Wasm semantic preservation for each path and compatible observations/ABI/environment. Wasm equality is not a general decision procedure for source equivalence.

Let L and T denote source and target under their semantics, W_L and W_T their compiled modules, and Obs the agreed result/trace relation. If L ~ W_L and T ~ W_T and W_L ~ W_T (where relations are composable, e.g. common decoded observations), L ~ T. If a bridge is only one-way refinement, do not reverse it: two implementations refining the same nondeterministic spec need not be equivalent. For deterministic total pure functions under sufficient resources and valid inputs, equality of decoded results and termination suffices. Exact bytes of the same valid closed module plus same instantiation/inputs/host semantics trivially identify the artifact, not its provenance. Equal hashes are practical identity checks subject to hash assumptions; they are not formal equality unless bytes checked.

## Failure modes
- Faulty compilers map two different sources to same constant module; identical bytes cannot establish either translation.
- Equivalent code compiles differently because of runtimes, layouts, optimization, imports, custom sections, instruction ordering. Removing metadata requires a sound observation policy; normalization isn't automatically semantics-preserving.
- Two modules call same import index but host behavior differs; same bytes can produce different observations across environments.
- A C program with UB, a JS number rounding error, PHP integer promotion, Rust checked arithmetic, or Go host-specific behavior cannot be wished away by lowering to Wasm. Source definedness is required.
- Wasm validation is type/structure checking, not proof of intended function.
- Equal behavior on finite samples is not universal equivalence; general program equivalence is undecidable. Finite loop-free bitvector fragments are decidable, though complexity remains.

## Candidate paths
W1 Stock compiler comparison. C/C++/Rust/Go can target Wasm with suitable toolchains; Lean's compilation and runtime add complexity. Python's Pyodide is CPython on Wasm; WordPress Playground compiles the PHP interpreter; Javy packages JS with a QuickJS-based execution path. These are useful execution targets but comparing a whole interpreter with a native module is impractical and does not prove source semantics. Treat as differential tests or conditional artifact evidence.
W2 Restricted target-subset -> formally modeled Wasm subset. Read exact generated target source independently; prove lowering to Wasm preserves target language meaning. Compare to proved Lean/Core -> Wasm via structural identity after sound normalization or semantic proof. Feasible for loop-free scalar fragments; target semantics and parser still needed. Compare cost to direct SVIR reification. No necessity to emit real Wasm bytes for an abstract witness, but if claiming exact Wasm binary correctness, parser/encoder relation is required.
W3 Core -> verified Wasm once, with generated host wrappers. Most attractive for shared deployment when runtime is acceptable; not a proof that separately written native target sources are equivalent. Host binding, WIT representation, memory copies, traps and effects must be modeled.
W4 Verified extraction from a proof assistant to Wasm. CertiCoq-Wasm proves ANF backend correctness against WasmCert-Coq; Peregrine explores shared extraction including a Lean frontend. Investigate supported terms, source bridge and cross-prover TCB. Not a drop-in verified Lean-to-Wasm compiler by assumption.

## Minimal witness profile
Pin a subset of WebAssembly 1.0 with i32 values, constants, arithmetic, comparisons, local.get/set, structured if, calls in finite acyclic graph, and return. Bool representation restricted to 0/1; i32 results decoded unsigned where needed. Exclude memory, imports, floats, traps, recursion and loops initially; define call-depth/resource limits. Formalize subset meaning in Lean or connect to existing mechanized semantics with explicit correspondence. Do not claim full WASM soundness from subset proof. For W2/W3 compare abstract syntax and check exact binary encoder/decoder binding before release. Host-independent pure functions minimize effects; richer components need explicit interfaces and trace relations.

## Recommendation
Preserve WASM as a first-class research path and deployment target, not mandatory oracle for all native backends. The original insight (common semantic witness) is better generalized as a proof-checked shared semantic hub. WASM may itself be the hub for low-level features if experiments show lower total proof effort, but initial bitvector expression semantics is simpler for automation and independent target adapters. Explore both on identical examples.

## References (public)
- W3C core 1.0: https://www.w3.org/TR/wasm-core-1/
- WasmCert mechanizations: https://www.doc.ic.ac.uk/~pg/publications/Watt2021Two.html
- CertiCoq-Wasm: https://doi.org/10.1145/3703595.3705879
- Pyodide: https://pyodide.org/en/stable/
- PHP interpreter: https://developer.wordpress.org/playground/developers/architecture/php-wasm-packages/
- Javy: https://shopify.engineering/javascript-in-webassembly-for-shopify-functions
- TinyGo: https://tinygo.org/docs/guides/webassembly/wasm/
- WIT and ABI: https://component-model.bytecodealliance.org/advanced/canonical-abi.html
