# Architecture decision: Option B — Lean-native restricted dialect

> 2026-12-08 research refinement: see [pre-implementation review](PREIMPLEMENTATION-REVIEW.md), [transpiler-first proposal](TRANSPILER-FIRST.md) and [experiment gates](EXPERIMENTS.md). D0 is documentation only. The candidate pilot explores early multi-target emission with Lean/C as initial assurance priorities; implementation and exact target order await design approval. This refines the earlier C-first implementation sequence, not the adopted Option B foundation.

Status: adopted direction, implementation not started. Date: 2026-12-08.

## Decision
ProofScript is a Lean-native language profile and compilation ecosystem for portable, mathematically verifiable software, designed for humans and AI agents. Keep full Lean 4 for specifications, proofs, tactics and mathematical models. Restrict executable programs to an explicitly specified subset with extensions only where needed. Reuse Lean parser, elaborator, kernel, Lake, tooling and Mathlib; do not fork Lean or build a replacement proof kernel. Start as a Lean package, not an independent parser or npm language implementation.

## Alternatives
- A: independent frontend and Lean backend. Costs duplicate parser, elaboration, tooling, compatibility, maintenance and proof correspondence; defer indefinitely unless evidence warrants it.
- B: restricted executable dialect, implemented as Lean extensions and a separately specified core. Selected: smaller semantics and proof surface, canonical patterns, portable lowering, reuse of Lean.
- C: unrestricted Lean plus compiler backends. Excellent integration but broader semantics, runtime requirements and portability/verification costs. Use as comparison baseline. A library-only implementation is preferred wherever it meets the same contracts.

B is not a claim that Lean cannot express these features. The distinction is a versioned executable contract, admission policy, evidence-producing compilation and measurable usability, not branding or syntax alone. If a Lean library/profile suffices, use it. Independent language identity must earn its cost.

## Two domains
Proof domain: full Lean, subject to explicit axiom/trust policy for release proofs. Arbitrary Mathlib reasoning is welcome; noncomputable proofs are erased, not transpiled. Execution domain: only admitted, computationally relevant expressions and dependency closure; no arbitrary elaborator execution at runtime, unsafe/partial/extern escapes or unmodeled primitives. Macro expansion may be supported only when the resulting executable meaning is checked; untrusted custom elaborators/plugins are excluded from the release build or explicitly trusted. Separate proof-only and executable dependencies. Preserve source locations for diagnostics.

Begin with ordinary .lean modules and explicit declarations/attributes or embedded syntax only when necessary. A .ps extension is optional later, not a requirement. Define canonical conventions and tooling before adding grammar. Use a deep embedding of a typed core as semantic authority; surface elaboration produces core plus evidence of correspondence. Do not confuse elaborated Lean Expr, compiler IR and formally defined executable core.

## Pipeline
Lean source + specifications -> Lean elaboration / proof checking -> admission and checked lowering -> typed core -> verified transformations -> target emission / certificate validation -> artifact + evidence manifest. A reference evaluator and formal semantics anchor core. Reject unsupported features rather than silently delegating to Lean runtime or target semantics.

Initial targets: C first, then WASM; Rust and TypeScript/JavaScript only after independent semantics and use cases justify them. Python, PHP, Java and other targets remain optional. Runtime-free means only for designated profiles, not an automatic property.

## Non-goals
No own proof kernel, broad Lean equivalence campaign, blanket source correctness, full C compiler, OS, custom package manager or multi-target feature parity in MVP. Do not import legacy PSKernel as a logical dependency. No self-hosting deadline.
