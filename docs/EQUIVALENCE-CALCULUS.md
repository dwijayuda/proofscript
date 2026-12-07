# Equivalence calculus, certificates and proof boundaries

Draft mathematical research specification. No implementation or machine-checked theorem yet.

## 1. Meaning and observation
For profile p, define a typed input domain D, a precondition A(x), a source Lean declaration f with result type R, an independent requirement Spec(x,r), Core program c, and exact target source bytes b in language t. Let parse_t(b)=a or fail. Let Eval_t(a, encode_t(x), E) be a partial operational observation relation. Observations include result, error, divergence, external trace and UB as needed. Initial pure profile has only defined termination with decoded result, under explicit resource/environment assumptions E. Model bool and U32 encodings and public boundary validation separately. Lean's logical function meaning is distinct from compiled Lean execution.

Desired theorem for all x satisfying A, for admitted artifact and related host:
  exists r_t, Eval_t(a, encode_t(x), E) = Return(r_t)
  and decode_t(r_t) = f(x).
  If theorem forall x, A(x) -> Spec(x,f(x)), then Spec(x,decode_t(r_t)).
For non-deterministic semantics use universal quantification over permitted target behaviors, progress/non-vacuity and required liveness. For invalid inputs claim only modeled rejection if wrapper checked. For larger profiles use relation on trace, heaps and resource representation; not simply final outputs.

## 2. Composition
Source certificate S: forall x, A(x) -> evalCore(c,x)=f(x).
Target bridge T: parse_t(b)=a, reify_t(a)=v with soundness theorem: under supported grammar/ABI and A, evaluation terminates, is defined, and decoded result equals evalSVIR(v,x). Include actual helpers, name resolution, order, aliasing, environment and assumptions. If parser unverified, explicitly trust parser-to-bytes relation; prefer proved restricted parser or independently validated parsing.
Equivalence certificate Q: forall x, A(x) -> evalSVIR(v,x)=evalCore(c,x).
Combine S,T,Q to derive target source theorem. The emitted Lean proof companion contains original function theorem, concrete c/v, source/target bridges and proof of Q, not merely a newly generated model with self-equality. Avoid circular validation by proving reifier semantics independently of emitter and checking actual artifact.

## 3. Two forms of certificates
Structural (cheap): use sound normalization N. Prove denotation N(e)=denotation e for each rewrite. If N(reify(a)) equals N(c) by structural comparison, semantic equality follows. N need not be complete/canonical for all equivalent programs; failure is inconclusive. A proof-carrying rewrite trace or kernel-checked comparison is acceptable. Equality of untrusted IR printed by emitter proves nothing.
Symbolic (flexible): for loop-free Boolean/BitVec functions, generate formula A(x) and (v(x) != c(x)), including error/definedness discrepancy. Prove unsatisfiable via Lean bitvector proofs or proof-producing SAT with checked LRAT; SAT witness is a counterexample. Symbolic lowering correctness is a theorem. Solver timeout/unknown -> no proof. Check resource limits, proof reproducibility and exact theorem statement. For recursive/looping/memory/effectful code later use invariants, induction, simulations, relational separation logic or bounded checks explicitly marked as such. No universal equivalence algorithm.

## 4. LeanSAT and trust policy
Lean bv_decide and bv_check are promising for fixed-width goals (OOPSLA 2025, DOI 10.1145/3763167). A verified bitblaster/checker does not automatically mean zero extra TCB: published approach uses compiled reflection and can trust Lean compiler; inspect pinned release implementation, axiom report and options (including debug.skipKernelTC). For strict kernel-only profile investigate reduction/replay or certificate proof reconstruction in the kernel, measure cost; otherwise label compiler-trusted reflection. Never disable checks or permit unauthorized axioms for assured builds. Do not present external SAT/SMT UNSAT as machine-checked evidence without a justified checker.

## 5. Example: bitvector equivalence
Given U32 input x, prove (x + 1) mod 2^32 equals target implementation under unsigned decoding. For JS output (x+1) >>> 0 with validated integer Number, sum <= 2^32, exact IEEE binary64 integer; >>> 0 implements unsigned modulo conversion. For C output cast after widened uint64 arithmetic with required exact-width typedefs, source is defined. For Rust wrapping_add is explicitly modular. Python and 64-bit PHP use mask with appropriate integer constraints. Model each primitive independently from normative target spec, not simply assign it the desired modular meaning. For Go uint32 addition wraps by language spec; check conversions and architecture assumptions. For all inputs symbolic equality follows once bridges justified. A mutated JS output missing >>>0 fails at max; a change from +1 to +2 produces a witness. Same logic applies to subtraction, branches and calls after modeling.

## 6. Beyond pure arithmetic
Strings: encoding, invalid sequences, normalization and length units. Numbers: arbitrary precision vs fixed bits, floating rounding/NaN/signed zero. Collections: equality, order, allocation, aliasing, identity. Exceptions: tagged errors and unwind effects. Loops: termination/invariants and resource bounds. IO: explicit interaction tree or labeled transition trace and host contracts. Concurrency: memory model, schedules, fairness, atomics and linearizability. Systems: pointer provenance, lifetime, ABI, memory layout and hardware behavior. Add separate profile capabilities; avoid common denominator that hides semantic differences.

## 7. Security and compositionality
Source-level functional equivalence does not imply constant-time execution, confidentiality, noninterference, robust safety under arbitrary hostile host contexts, performance equality or memory use equality. Explicitly choose observations and adversary; add robust compilation/contextual refinement and side-channel proofs only as separate research. Modules require linked dependencies and interface contracts, with environment and resource assumptions. Source/target identity, proof replay, trusted parser/model/solver/host scope are recorded independently.
