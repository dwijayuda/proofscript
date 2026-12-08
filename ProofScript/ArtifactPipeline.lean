import ProofScript.Admission
import ProofScript.Theory.Artifact

/-! I1c candidate: additive guard and generic exact artifact replay. The
existing Core, admission, and certified canonical backends are unchanged. -/
namespace ProofScript.ArtifactPipeline
open Core Artifact Lean Meta

def limit : Nat := 1024
def cap (n : Nat) : Nat := min (limit + 1) n
def times (a b : Nat) : Nat := cap (a * b)
def plus (a b : Nat) : Nat := cap (a + b)

-- All leaves are positive. Bound work without constructing a target AST.
-- Products conservatively account for continuation duplication in C/JS and
-- the environment records the cost of duplicated substituted let RHSs.
def varCost : Core.Var Γ t → List Nat → Nat
  | .here, x :: _ => x
  | .there v, _ :: xs => varCost v xs
  | _, [] => limit + 1

def cost : Core.Term Γ t → List Nat → Nat
  | .var v, env => varCost v env
  | .boolean _, _ => 1
  | .word _, _ => 1
  | .unit, _ => 1
  | .bind a b, env =>
    let x := cost a env
    times (times 3 x) (cost b (x :: env))
  | .branch c a b, env =>
    times (times 3 (cost c env)) (plus (cost a env) (cost b env))
  | .bnot a, env => times 3 (cost a env)
  | .add a b, env => times (times 3 (cost a env)) (cost b env)
  | .sub a b, env => times (times 3 (cost a env)) (cost b env)
  | .eqWord a b, env => times (times 3 (cost a env)) (cost b env)
  | .ult a b, env => times (times 3 (cost a env)) (cost b env)

def preflight (e : Core.Term Γ t) : Bool :=
  Γ.length <= 16 && cost e (List.replicate Γ.length 1) <= limit

-- No claim that external parser or native toolchain implements the model.
theorem checked_source (target : Target) (e : Core.Term Γ t) (bs : Bytes)
    (h : checkBytes target e bs = true)
    {D : Type} {source : D → Core.Val t} {enc : D → Core.Env Γ}
    (corr : Core.Corresponds source enc e) :
    bs = artifact target e ∧
      ∀ d o, targetNorm target e (enc d) o ↔ o = .returned (source d) := by
  refine ⟨(check_bytes_sound target e bs h).2, ?_⟩
  intro d o
  rw [target_norm_iff, corr d]

theorem checked_c_grammar (e : Core.Term Γ t) (bs : Bytes)
    (h : checkBytes .c e bs = true) : CFileGrammar (Certified.cProgram e) bs := by
  rw [(check_bytes_sound .c e bs h).2]
  exact c_file_grammar _

theorem checked_js_grammar (e : Core.Term Γ t) (bs : Bytes)
    (h : checkBytes .js e bs = true) : JFileGrammar (Certified.jProgram e) bs := by
  rw [(check_bytes_sound .js e bs h).2]
  exact j_file_grammar _

def targetExpr : Target → Expr
  | .c => mkConst ``Target.c
  | .js => mkConst ``Target.js
  | .wasm => mkConst ``Target.wasm

def prove (name : Name) (value : Expr) : MetaM Unit := do
  let value ← instantiateMVars value
  let statement ← instantiateMVars (← inferType value)
  unless !value.hasMVar && !value.hasFVar && !statement.hasMVar && !statement.hasFVar do
    throwError "PS_OPEN_ARTIFACT_PROOF"
  addDecl (.thmDecl {name, levelParams := [], type := statement, value})
  Admission.audit name

-- An exact proposition is constructed from the observed data. The kernel,
-- not native_decide or a claimed hash, checks the reduction.
def proveTrue (name : Name) (p : Expr) (diagnostic : String) : MetaM Unit := do
  let yes := mkConst ``Bool.true
  unless ← withTransparency .all (isDefEq p yes) do throwError "{diagnostic}"
  let statement ← mkEq p yes
  addDecl (.thmDecl {name, levelParams := [], type := statement, value := ← mkEqRefl yes})
  Admission.audit name

def prepare (scope source : Name) : MetaM Admission.Admission := do
  let a ← Admission.publish scope source `I1cCertificate.source
  -- This check is performed before any call to artifact, fits or checkBytes.
  proveTrue `I1cCertificate.budget (← mkAppM ``preflight #[a.code]) "PS_ARTIFACT_BUDGET"
  return a

def receipt (a : Admission.Admission) (source : Name) : String :=
  String.intercalate "\n" [
    "PS-Scalar-0.1 / I1c candidate v1",
    "source=" ++ toString source,
    "signature=" ++ reprStr a.signature,
    "result=" ++ reprStr a.result,
    "helpers=" ++ reprStr a.helpers,
    "deps=" ++ reprStr a.deps,
    "statement=" ++ reprStr a.statement,
    "proof=" ++ reprStr a.proof,
    "packedStatement=" ++ reprStr a.packedStatement,
    "packedProof=" ++ reprStr a.packedProof] ++ "\n"

def check (scope source : Name) (out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile out (receipt a source)

def targets : List (Target × String) := [(.c,"artifact.c"),(.js,"artifact.mjs"),(.wasm,"artifact.wasm")]

-- Unsafe evaluation is only a producer implementation detail. Its result is
-- subsequently checked by the separate kernel replay path below.
unsafe def emit (scope source : Name) (out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile (out / "receipt.txt") (receipt a source)
  for (target, file) in targets do
    let expr ← mkAppM ``artifact #[targetExpr target, a.code]
    let bytes ← evalExpr (List Nat) (mkApp (mkConst ``List [Level.zero]) (mkConst ``Nat)) expr
    unless bytes.length <= 65536 && bytes.all (· < 256) do throwError "PS_ARTIFACT_SIZE"
    IO.FS.writeBinFile (out / file) ⟨(bytes.map UInt8.ofNat).toArray⟩

-- No producer code or proof module is imported. Re-admit the trusted source,
-- prove byte equality on literal observed bytes, then compose with the exact
-- packed source certificate and the existing grammar theorem.
def verify (scope source : Name) (input out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile out (receipt a source)
  for (target, file) in targets do
    let bytes ← IO.FS.readBinFile (input / file)
    unless bytes.size <= 65536 do throwError "PS_ARTIFACT_SIZE"
    let lit ← mkListLit (mkConst ``Nat) (bytes.data.toList.map (fun b => mkNatLit b.toNat))
    let tag := targetExpr target
    let name := `I1cCertificate ++ Name.mkSimple (targetName target)
    let checked := name ++ `checked
    proveTrue checked (← mkAppM ``checkBytes #[tag,a.code,lit]) "PS_ARTIFACT_BYTES"
    prove (name ++ `semantic) (← mkAppM ``checked_source #[tag,a.code,lit,mkConst checked,mkConst `I1cCertificate.source.packed])
    let grammar := match target with
      | .c => ``checked_c_grammar
      | .js => ``checked_js_grammar
      | .wasm => ``wasm_checked_grammar
    prove (name ++ `grammar) (← mkAppM grammar #[a.code,lit,mkConst checked])

end ProofScript.ArtifactPipeline
