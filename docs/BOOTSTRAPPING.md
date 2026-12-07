# Long-term bootstrapping and self-hosting

Goal: use existing infrastructure to build increasingly verified replacements where worthwhile. Self-hosting is an engineering property, not a correctness proof.

Stage 0: Lean-based ProofScript frontend + verified/validated C emission + existing compiler/toolchain. Stage 1: build useful systems libraries in ProofScript; expand the language only to express necessary algorithms and machine interfaces. Stage 2: implement a small C-subset compiler or direct native ProofScript compiler in ProofScript. Compile it through the existing toolchain to obtain a seed executable. Stage 3: use that executable to compile its own supported generated source (for the C route) or ProofScript source (direct route). Stage 4: compare independently built stages, validate equivalence and reproduce builds. Stage 5: replace external assembler, linker and runtime components only if worthwhile.

C route:
    compiler.ps -> generated compiler.c -> existing C compiler -> seed
    compiler.ps -> generated compiler.c -> seed C compiler -> successor
The seed C compiler must support the generated dialect, ABI and required runtime. The ProofScript-to-C frontend remains a dependency until it too is self-hosted. Full ISO C support is unnecessary for the bootstrap if the emitted subset suffices. A direct compiler can skip the C compiler entirely.

Self-hosting ProofScript does not require reimplementing all Lean tactics or replacing the Lean kernel; proof checking can remain independent. Bootstrapping the full Lean toolchain is a distinct and optional research program. Use diverse double compilation or independently checked builds to investigate trusting-trust attacks; matching stage binaries alone does not prove correctness. Track bootstrap seeds, provenance, dependency closure and explicit trusted computing base.

## Systems frontier
Turing completeness does not imply hardware accessibility or verified low-level behavior. Need explicit fixed-width operations, memory/provenance/layout, calling conventions, allocation, atomics, interrupt/IO semantics, assembly escape policies and bare-metal startup. An OS or driver theorem is conditional on its formal ISA, devices and environment. Physical hardware, specifications, logical assumptions and remaining unverified tools remain trust boundaries. Hardware description generation is a possible research extension, not a requirement.

The vision is to author compilers, libraries, applications and potentially foundational system software in ProofScript with stated guarantees. Do not claim literally everything can be verified, that rewriting software automatically makes it correct, or that independence is intrinsically better than reliable reuse.
