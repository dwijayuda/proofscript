# I1b — Proof-producing admission of ordinary Lean declarations

Status: I1b READY_FOR_APPROVAL subject to final exact review-head CI and preservation verification; owner approval required. Owner approved I1a at 0cbf1ab6a35ff9ea62b34cdadf4bf07ab6d2c14b and authorized I1b only. No I1c CLI, artifact packaging, production backend changes, profile widening, external dependency adoption or merge. Feature branch feature/i1b-admission; draft PR #5 against research/i1a-feasibility.

## Architecture and research

I1a reuse decision remains in effect: ordinary Lean 4.36.0, existing typed Core, proof-producing rather than trusted extractor. No replacement parser or proof kernel. Lean's Expr representation and MetaM local context are used, not syntax string matching; declaration lookup uses the actual kernel environment. References: [Lean Expr](https://lean-lang.org/doc/api/Lean/Expr.html), [Meta.Basic](https://lean-lang.org/doc/api/Lean/Meta/Basic.html), [AppBuilder](https://lean-lang.org/doc/api/Lean/Meta/AppBuilder.html), [AddDecl](https://lean-lang.org/doc/api/Lean/AddDecl.html), [proof validation](https://lean-lang.org/doc/reference/latest/ValidatingProofs/). APIs verified against pinned v4.36.0 build; newer online docs are reference, not version evidence. Lean compiler extern/implemented_by metadata checked explicitly; kernel logical values are not identical to arbitrary compiled behavior. No external code incorporated.

AdmissionContract.lean defines Args Γ as nested ordered products with Unit tail, explicit encode and decode, defaultArgs, both inverse theorems, args_inhabited and encoding_surjective. These additive proofs do not modify any approved T0–T8 theorem. Env remains approved typed Core.Env. This gives total input domain and coverage; no arbitrary host input admission.

Admission.lean retrieves a named ordinary DefinitionVal (safe, monomorphic, no extern/implemented_by); rejects unknown/non-definition/opaque roots. Source namespace is explicit and helpers must be in that namespace, full scalar application, ordinary and acyclic; original named constant is never replaced by a user-provided model. lambdaTelescope creates ordered fresh local identities. quoteExpr recognizes actual elaborated application heads, local fvar identity, letE with fresh local binder, and exact pinned primitive instance shapes. Helpers are unfolded by bounded beta application; even unused helper arguments and unselected branches/unused lets are checked. PrimitiveRefs is an exact direct-name allowlist for pinned ordinary type/instance/primitive heads and approved locally traversed helper declarations, not a broad library namespace allowlist. Unknown direct deps, custom instances and aliases not in this recognizer refused. Full recursive type/value constant inventory (including available opaque/theorem values) uses getUsedConstants, unknown refs refused, 20,000 worklist fuel, source and both emitted theorem axiom closure audited using collectAxioms. Pinned Lean's own internal logical primitives are a trust boundary; ordinary imported theorem axiom summary may not expose all original proof bodies. This is a logical environment inventory, not exact external file/byte closure binding. That is I1c.

Every admitted definition constructs an intrinsically typed closed Core.Term (typed constructor applications checked by Lean). Quote traversal depth <=128, cumulative visit budget 512 (including discarded helper arguments), argument count <=16, unsigned literals in 0..2^32-1. These bound this metaprogram's specific operations, not a complete runtime/memory guarantee; heartbeats and trusted process resource isolation still needed. I1c must independently bound potentially exponential target emission *before* expansion.

Two kernel-checked theorems per accepted source:
1. Curried theorem: forall original ordered scalar arguments, Core.eval generatedTerm (Env.cons x0 (... Env.nil)) = actualOriginalDeclaration x0 ... . No preconditions, no source substitution.
2. Packed theorem: Core.Corresponds (fun p : Args Γ => actualOriginalDeclaration p.1 p.2.1 ...) (encode Γ) generatedTerm. The generic inverse and inhabitation proofs establish nonempty/full input coverage. Packed source identity and argument projections independently inspected. Both generated proofs use definitional equality then Eq.refl, added with Lean.addDecl; proof/statement must be closed. If no definitional equality, reject instead of assuming proof or using unsafe reflection. Definitional equality is sufficient for this admitted profile and demonstrated corpus; not a complete arbitrary Lean extraction algorithm. Kernel checking and fresh replay are distinct from policy checking: even a mathematically equal but unapproved custom instance is refused. Publication uses preflight name collision check and environment rollback on caught publication exception; not an OS transaction or hostile metaprogram sandbox.

## Supported admitted elaborated subset (no profile expansion)

- Scalar types: ordinary Bool, BitVec 32, Unit. Ordinary definitions with explicit lambda telescope; zero arguments supported. No proof arguments, higher-order, dependent argument type, polymorphism, arbitrary alias/instance or custom type.
- All eleven Core constructors: var, boolean, word, unit, bind, branch, bnot, add, sub, eqWord, ult. Recognizer supports pinned elaborations of literals, +/-, !, if Bool then ... else ..., decide(x = y) on words and decide(x.toNat < y.toNat), and controlled helper inlining. Unsupported equivalent syntactic formulations may refuse. Does not claim complete recognition of all mathematically equivalent scalar definitions.
- No multiplication, division, Nat/Int executable values, collections, recursion, user instances, arbitrary casts, external computation, native_decide or arbitrary proof erasure. No arbitrary source parsing or evaluation of untrusted project commands. Run only in trusted elaborated environment. Exact allowed axiom list propext, Classical.choice, Quot.sound; no arbitrary axiom, sorryAx, Lean.trustCompiler or other native reflection assumption. No claim of security against malicious imported meta-code, tampered toolchain or custom kernel environment.
- Original theorem identity is checked in the actual environment. No cryptographic signature, external artifact manifest, ABI wrappers, byte emission, generic bundle replay or CLI introduced. T7/T8 existing fixed artifact workflow preserved. Domain specification satisfaction remains separate from translation correspondence.

## Use from trusted Lean code (experimental API)

```lean
import ProofScript.Admission
open Lean Meta Elab Command
namespace ExampleSource
def deduct (a b : BitVec 32) : BitVec 32 := a - b
end ExampleSource

run_cmd liftTermElabM do
  let a ← ProofScript.Admission.publish `ExampleSource `ExampleSource.deduct `ExampleCertificate.deduct
  logInfo m!"{a.statement}"
#check ExampleCertificate.deduct
#check ExampleCertificate.deduct.packed
```

No fixture-name special cases in the admission implementation. API returns closed term Expr, exact theorem statements/proofs, signature/result, encountered constructors/helper names and source closure inventory. It expects an ordinary Lean elaborated environment and intentionally refuses outside its small supported syntax. Future I1c will introduce artifact serialization and independent file-based replay; not implemented here.

## Reproducible tests and review

Separate tests/i1b/Sources.lean (ordinary Lean definitions, no ProofScript import), AdmissionTests.lean (actual automatic MetaM admission), Independent.lean (reviewed theorem statements, semantic counterexamples, structural source and encoder inspection, strict axiom audit). No manual Core term fed to the extractor. Independent expected statements check subtraction, swapped helper arguments and shadowed let variables. Wrong-order and helper substitution correspondences are proved impossible at a concrete boundary input. Independent inspect all generated theorem RHS source constant and ordered telescope, nested Env.cons arguments, same packed Core code, encode constant and packed argument projections. Every accepted certificate axiom set checked. Replaying the stored module with leanchecker --fresh uses the same pinned reference kernel, not a second implementation. Negative source fixture includes intentionally unauthorized axioms/extern declarations solely to test refusal; independent accepted certificate closure excludes them. Kernel can load axiom declarations, so proof replay alone is not policy checking.

Run exact workflow .github/workflows/i1b.yml: install pinned Lean; lake update and assert zero external packages; clean baseline build; lake build ProofScript.Admission; compile fixture source, generated theorem module and independent review module; fresh kernel replay of ProofScript and Independent. LEAN_PATH contains separate i1b-evidence directory for fixture modules. Source, statement and dependency logs and compiled test modules archived by CI for reviewer, not a trusted producer bundle. No I1c replay of untrusted files. Approved theory and planning files protected by Git diff from approved baseline. 

First fully successful candidate fc936cb876b308b175ae2b9c92c03a3cc57254e6: [push 48010379929](https://github.com/dwijayuda/proofscript/actions/runs/48010379929), [PR 48010386982](https://github.com/dwijayuda/proofscript/actions/runs/48010386982), completed success. Actual logs: 16 automatic source admissions (32 curried+packed proofs), 11/11 constructor coverage, 21 negative definitions refused with expected diagnostics, independent review 32 certificates, clean baseline build and fresh kernel recheck. Hardened candidate 7a4e603be333f933a059ab989f29c678733cc841 adds explicit instance shape recognition, total traversal limit, rollback and packed source-order audit, plus implemented_by and expansion refusal cases (23 negative definitions). Both [push 48010755694](https://github.com/dwijayuda/proofscript/actions/runs/48010755694) and [PR 48010765829](https://github.com/dwijayuda/proofscript/actions/runs/48010765829) completed successfully, logs inspected: 16 admissions, 23/23 expected negative diagnostics, 11/11 constructor coverage, 32/32 independent audits, fresh kernel recheck of approved theory and independent certificate module. [Evidence archive](https://github.com/dwijayuda/proofscript/actions/runs/48010755694/artifacts/16144783871), 49,397 bytes, SHA256 a882924012fcf7e949bd272354134718a8b476d96eb5fd483f0b71ef9595528a. Final documentation-only review head must also pass exact push/PR CI before requesting approval.

Early candidates failed on Lean reserved identifier, negative fixture missing noncomputable modifier, expected diagnostic mismatch, dependent encoder inverse simplification and dependent Core.Corresponds index inference. Fixed with explicit constructor equations and indices, without weakening approved theory or acceptance gates. No prior theorem modified. See Git history and failed workflow logs for actual intermediate outcomes.

## Next stage boundary

I1b only. I1c remains unauthorized: generalize exact artifact evidence and resource-bounded generation/replay with the admitted Core and theorem identities, strict input/ABI metadata, exact file closure, adversarial mutations and independent runtime oracle as specified by roadmap. Do not begin I1c or merge until explicit owner approval at verified I1b review SHA.

## Acceptance matrix

| Gate | Disposition |
|---|---|
| Ordinary elaborated Lean declaration admission, no fixture-name mapping | PASS at hardened executable head; actual generated typed terms and theorems |
| At least 12 unseen definitions covering all eleven Core constructors | PASS 16 definitions, 11/11 |
| At least 12 negative cases including unsafe assumptions and substitution | PASS 23 diagnostic refusals; wrong-order and wrong-helper theorem counterexamples independently checked |
| Exact source identity and ordered arguments | PASS independent curried and packed theorem statement audit, checked named original declaration and nested Env.cons/projections |
| Nonempty input coverage | PASS generic Args inhabited, encode/decode inverse and encoder surjectivity theorems |
| Dependency closure and strict axiom checks | PASS source and certificate transitive axioms checked, direct pinned primitive and checked helper allowlist, logical environment closure inventory |
| Independent recheck | PASS 32 certificates inspected, reference kernel fresh replay succeeded; not independent kernel implementation |
| Preserve T0–T8 and I1a | PASS 3583 protected paths compared against exact T8 tree with zero changes; original PR #3/#4 heads, main and legacy unchanged at review |
| Final exact review-head CI | Required; check push and PR completion on exact final commit |
| Owner authorization | I1b pending owner approval; I1c not authorized |

No claim of I1c external closure/byte identity, arbitrary Lean source support or native execution correctness. No dependency adoption. The protected baseline runtime and artifact regression programs are unchanged; the I1b workflow checks clean baseline build and fresh kernel replay, not a rerun of all previous native runtime conformance tests. The previously approved T8 exact CI remains their evidence. No CLI or artifact packaging.
