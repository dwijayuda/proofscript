# T1 verification — in progress

Owner approved T0 at b72fbebcfaac16c5e8700e121b83978ce938aa72 and authorized T1 only. Prior failed run: https://github.com/dwijayuda/proofscript/actions/runs/47925877241. No manifest was present and Lean action did not reach build. No local Lean installation/network access; use GitHub-hosted CI. Lean 4.36.0 remains pinned. No external Lake dependency; generate the genuine manifest via lake update on every clean run, assert empty packages, clean build. No fake manifest.

T1 changes: WP and image adjunction, relational identity/associativity, monotonicity, refinement-as-image, explicit N1 and N3. Retain existing N2, foundational definitions, equivalence, property transfer and witness transitivity. Existing Translation/Example modules must compile coherently but are not approved stages.

Axiom audit: explicit #print axioms for named declarations plus per-declaration Lean.collectAxioms namespace sweep including generated declarations in defining modules. Allowed standard logical axioms: propext, Classical.choice, Quot.sound; reject all others. Source scan is defense in depth only. Lean upstream issue https://github.com/leanprover/lean4/issues/15226 reports under-reporting on imported inductives; therefore audit inside defining modules, not just one importing module. The audit does not constitute an independent kernel or exhaustive audit of Lean standard library; no claim of absolute absence of toolchain bugs. See actual CI logs before asserting any results.

Status: IN_PROGRESS, pending exact-head successful build/audit, theorem inventory and observed counterexample results. No T2 work.
