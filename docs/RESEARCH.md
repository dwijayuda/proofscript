# Research agenda and reference projects

> 2026-12-08 research refinement: see [pre-implementation review](PREIMPLEMENTATION-REVIEW.md), [transpiler-first proposal](TRANSPILER-FIRST.md) and [experiment gates](EXPERIMENTS.md). D0 is documentation only. The candidate pilot explores early multi-target emission with Lean/C as initial assurance priorities; implementation and exact target order await design approval. This refines the earlier C-first implementation sequence, not the adopted Option B foundation.

These are starting points to investigate, not claims of novelty or completed literature review. Pin exact versions and examine licenses, assumptions and theorem statements before adopting code.

- Lean 4 reference and source: https://lean-lang.org/doc/reference/latest/ and https://github.com/leanprover/lean4 — extension, elaboration, proof checking, compiler and runtime.
- Lean4Lean: https://github.com/digama0/lean4lean — independent Lean typechecker and formalization direction; optional long-term research, not a replacement dependency.
- F* / Low* and KaRaMeL: https://fstar-lang.org/ and https://github.com/FStarLang/karamel — restricted verified low-level source and C extraction.
- CompCert: https://compcert.org/ — semantic preservation for supported C and architectures; study precise assumptions.
- CakeML: https://cakeml.org/ — verified compiler and bootstrapping precedent.
- seL4: https://sel4.systems/ — kernel verification and explicit system assumptions.
- Lean-MLIR: https://github.com/opencompl/lean-mlir — mechanized IR semantics and transformations.

Questions: What is the smallest useful core? Can plain Lean libraries achieve identical assurance and agent usability? Can lowering certificates be checked independently of the frontend? How do C integer promotions, defined behavior, ABI, compiler and runtime assumptions affect refinement? Which target subsets share semantics without hiding differences? What benchmark provides fair evidence of improved AI development? How small can the trusted base be without compromising practical usefulness?

Research must report negative results, unsupported features and alternatives. Review current literature and actual implementation versions before making novelty claims. Favor reuse and reproducible prototypes over speculative architecture.
