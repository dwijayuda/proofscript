import ProofScript.Shared.TextArtifact
import ProofScript.Shared.WArtifact
import ProofScript.ArtifactPipeline

/-! Separate I2a candidate profile. Admission and exact named telescope
certificates are reused unchanged. The verifier receives observed bytes,
not producer proofs. C/JS external parser agreement remains conditional;
the formal local-name/assignment grammar gate is not yet complete. -/
namespace ProofScript.Shared.Pipeline
open Core Artifact Lean Meta

def profile : String := "PS-Scalar-Shared-0.2 / I2a candidate v1"

def bytes (target : Target) (e : Term Γ t) : Bytes :=
  match target with
  | .c => TextArtifact.cBytes e
  | .js => TextArtifact.jBytes e
  | .wasm => WArtifact.bytes e

def checkBytes (target : Target) (e : Term Γ t) (observed : Bytes) : Bool :=
  match target with
  | .c => TextArtifact.checkC e observed
  | .js => TextArtifact.checkJ e observed
  | .wasm => WArtifact.checkBytes e observed

theorem c_checked_model (e : Term Γ t) (observed : Bytes)
    (h : checkBytes .c e observed = true)
    {D : Type} {source : D → Val t} {enc : D → Env Γ}
    (corr : Corresponds source enc e) :
    observed = bytes .c e ∧
    (∀ d, ∃ v, CLocal.Runs (Certified.cEnv (enc d)) (CLocal.program e) v) ∧
    (∀ d v, CLocal.Runs (Certified.cEnv (enc d)) (CLocal.program e) v →
      Certified.cDecode t v = some (source d)) ∧
    (∀ parse : Bytes → Option (CLocal.Local (Γ.map Certified.cTy) (Certified.cTy t)),
      parse (bytes .c e) = some (CLocal.program e) →
      parse observed = some (CLocal.program e)) := by
  have he := (TextArtifact.check_c_sound e observed h).2
  refine ⟨he, fun d => ⟨_,CLocal.program_defined e (enc d)⟩, ?_, ?_⟩
  · intro d v hv
    rw [← corr d]
    exact CLocal.program_decoded e (enc d) v hv
  · intro parse hp
    rw [he]
    exact hp

theorem j_checked_model (e : Term Γ t) (observed : Bytes)
    (h : checkBytes .js e observed = true)
    {D : Type} {source : D → Val t} {enc : D → Env Γ}
    (corr : Corresponds source enc e) :
    observed = bytes .js e ∧
    (∀ d, ∃ v, JLocal.Runs (Certified.jEnv (enc d)) (JLocal.program e) v) ∧
    (∀ d v, JLocal.Runs (Certified.jEnv (enc d)) (JLocal.program e) v →
      Certified.jDecode t v = some (source d)) ∧
    (∀ parse : Bytes → Option (JLocal.Local (Γ.map Certified.jTy) (Certified.jTy t)),
      parse (bytes .js e) = some (JLocal.program e) →
      parse observed = some (JLocal.program e)) := by
  have he := (TextArtifact.check_j_sound e observed h).2
  refine ⟨he, fun d => ⟨_,JLocal.program_defined e (enc d)⟩, ?_, ?_⟩
  · intro d v hv
    rw [← corr d]
    exact JLocal.program_decoded e (enc d) v hv
  · intro parse hp
    rw [he]
    exact hp

def certificateRoot (source : Name) : Name := `I2aCertificate ++ source

def prepare (scope source : Name) : MetaM Admission.Admission := do
  let cert := certificateRoot source
  let a ← Admission.publish scope source (cert ++ `source)
  ArtifactPipeline.proveTrue (cert ++ `budget)
    (← mkAppM ``Shared.preflight #[a.code]) "PS_SHARED_BUDGET"
  return a

def receipt (a : Admission.Admission) (source : Name) : MetaM String := do
  let cert := certificateRoot source
  return String.intercalate "\n" [
    profile,
    "source=" ++ toString source,
    "signature=" ++ String.intercalate "," (a.signature.map typeName),
    "result=" ++ typeName a.result,
    "helpers=" ++ reprStr a.helpers,
    "sourceAxioms=" ++ reprStr (← collectAxioms source),
    "sourceProofAxioms=" ++ reprStr (← collectAxioms (cert ++ `source)),
    "packedProofAxioms=" ++ reprStr (← collectAxioms (cert ++ `source.packed)),
    "deps=" ++ reprStr a.deps,
    "statement=" ++ reprStr a.statement,
    "proof=" ++ reprStr a.proof,
    "packedStatement=" ++ reprStr a.packedStatement,
    "packedProof=" ++ reprStr a.packedProof,
    "certificate=" ++ toString (cert ++ `source),
    "packedCertificate=" ++ toString (cert ++ `source.packed)] ++ "\n"

def check (scope source : Name) (out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile out (← receipt a source)

def certifyBytes (source : Name) (a : Admission.Admission)
    (target : Target) (observed : List Nat) : MetaM Unit := do
  unless observed.length <= 65536 && observed.all (· < 256) do
    throwError "PS_SHARED_ARTIFACT_SIZE"
  let lit ← mkListLit (mkConst ``Nat) (observed.map mkNatLit)
  let cert := certificateRoot source
  let name := cert ++ Name.mkSimple (targetName target)
  let checked := name ++ `checked
  ArtifactPipeline.proveTrue checked
    (← mkAppM ``checkBytes #[ArtifactPipeline.targetExpr target,a.code,lit]) "PS_SHARED_BYTES"
  let thm := match target with
    | .c => ``c_checked_model
    | .js => ``j_checked_model
    | .wasm => ``WArtifact.checked_source
  ArtifactPipeline.prove (name ++ `semantic)
    (← mkAppM thm #[a.code,lit,mkConst checked,mkConst (cert ++ `source.packed)])

-- Producer execution is not proof evidence; exact checked propositions
-- are added as kernel-checked theorems. Caller stages before publication.
unsafe def emit (scope source : Name) (out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile (out / "receipt.txt") (← receipt a source)
  for (target,file) in ArtifactPipeline.targets do
    let expr ← mkAppM ``bytes #[ArtifactPipeline.targetExpr target,a.code]
    let bs ← evalExpr (List Nat) (mkApp (mkConst ``List [Level.zero]) (mkConst ``Nat)) expr
    certifyBytes source a target bs
    IO.FS.writeBinFile (out / file) ⟨(bs.map UInt8.ofNat).toArray⟩

def verify (scope source : Name) (input out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile out (← receipt a source)
  for (target,file) in ArtifactPipeline.targets do
    let bs ← IO.FS.readBinFile (input / file)
    certifyBytes source a target (bs.data.toList.map UInt8.toNat)

end ProofScript.Shared.Pipeline
