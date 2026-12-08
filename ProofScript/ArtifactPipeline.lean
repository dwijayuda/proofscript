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

-- Positive path counts and aggregate per-path work bound. Counting both
-- syntactic branches, even mutually exclusive ones, is intentional. A bind
-- stores its RHS summary rather than materializing the substituted tree.
-- Sequential composition multiplies path counts (C/JS CPS duplication);
-- aggregate work is additive on a straight-line, branch-free chain.
structure Work where
  paths : Nat
  weight : Nat
  deriving Repr

def leaf : Work := ⟨1, 2⟩
def overflow : Work := ⟨limit+1, limit+1⟩

def sequence (a b : Work) (overhead : Nat) : Work :=
  let p := times a.paths b.paths
  ⟨p, plus (plus (times a.weight b.paths) (times b.weight a.paths)) (times overhead p)⟩

def alternatives (a b : Work) : Work :=
  ⟨plus a.paths b.paths, plus a.weight b.weight⟩

def varCost : Core.Var Γ t → List Work → Work
  | .here, x :: _ => x
  | .there v, _ :: xs => varCost v xs
  | _, [] => overflow

def cost : Core.Term Γ t → List Work → Work
  | .var v, env => varCost v env
  | .boolean _, _ => leaf
  | .word _, _ => leaf
  | .unit, _ => leaf
  | .bind a b, env =>
    let x := cost a env
    sequence x (cost b (x :: env)) 1
  | .branch c a b, env =>
    sequence (cost c env) (alternatives (cost a env) (cost b env)) 3
  | .bnot a, env =>
    let x := cost a env
    ⟨x.paths, plus x.weight (times 3 x.paths)⟩
  | .add a b, env => sequence (cost a env) (cost b env) 3
  | .sub a b, env => sequence (cost a env) (cost b env) 3
  | .eqWord a b, env => sequence (cost a env) (cost b env) 3
  | .ult a b, env => sequence (cost a env) (cost b env) 3

def preflight (e : Core.Term Γ t) : Bool :=
  let work := cost e (List.replicate Γ.length leaf)
  Γ.length <= 16 && work.paths <= limit && work.weight <= limit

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

def certificateRoot (source : Name) : Name := `I1cCertificate ++ source

def prepare (scope source : Name) : MetaM Admission.Admission := do
  let cert := certificateRoot source
  let a ← Admission.publish scope source (cert ++ `source)
  -- This check is performed before any call to artifact, fits or checkBytes.
  proveTrue (cert ++ `budget) (← mkAppM ``preflight #[a.code]) "PS_ARTIFACT_BUDGET"
  return a

def receipt (a : Admission.Admission) (source : Name) : MetaM String := do
  let sourceAxioms ← collectAxioms source
  let cert := certificateRoot source
  let sourceProofAxioms ← collectAxioms (cert ++ `source)
  let packedProofAxioms ← collectAxioms (cert ++ `source.packed)
  return String.intercalate "\n" [
    "PS-Scalar-0.1 / I1c candidate v1",
    "source=" ++ toString source,
    "signature=" ++ String.intercalate "," (a.signature.map typeName),
    "result=" ++ typeName a.result,
    "helpers=" ++ reprStr a.helpers,
    "sourceAxioms=" ++ reprStr sourceAxioms,
    "sourceProofAxioms=" ++ reprStr sourceProofAxioms,
    "packedProofAxioms=" ++ reprStr packedProofAxioms,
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

def targets : List (Target × String) := [(.c,"artifact.c"),(.js,"artifact.mjs"),(.wasm,"artifact.wasm")]

-- The same mathematical check is applied to actual byte lists in both
-- producer and independently rebuilt verifier. Only the producer calls evalExpr.
def certifyBytes (source : Name) (a : Admission.Admission) (target : Target) (bytes : List Nat) : MetaM Unit := do
  unless bytes.length <= 65536 && bytes.all (· < 256) do throwError "PS_ARTIFACT_SIZE"
  let lit ← mkListLit (mkConst ``Nat) (bytes.map mkNatLit)
  let tag := targetExpr target
  let cert := certificateRoot source
  let name := cert ++ Name.mkSimple (targetName target)
  let checked := name ++ `checked
  proveTrue checked (← mkAppM ``checkBytes #[tag,a.code,lit]) "PS_ARTIFACT_BYTES"
  prove (name ++ `semantic) (← mkAppM ``checked_source #[tag,a.code,lit,mkConst checked,mkConst (cert ++ `source.packed)])
  let grammar := match target with
    | .c => ``checked_c_grammar
    | .js => ``checked_js_grammar
    | .wasm => ``wasm_checked_grammar
  prove (name ++ `grammar) (← mkAppM grammar #[a.code,lit,mkConst checked])

-- Unsafe evaluation is an implementation detail, never proof evidence.
-- Do not publish any output bundle unless all checks and fresh replay succeed.
unsafe def emit (scope source : Name) (out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile (out / "receipt.txt") (← receipt a source)
  for (target, file) in targets do
    let expr ← mkAppM ``artifact #[targetExpr target, a.code]
    let bytes ← evalExpr (List Nat) (mkApp (mkConst ``List [Level.zero]) (mkConst ``Nat)) expr
    certifyBytes source a target bytes
    IO.FS.writeBinFile (out / file) ⟨(bytes.map UInt8.ofNat).toArray⟩

-- No producer code or proof module is imported. Re-admit the trusted source,
-- then check independently observed bytes against that exact source.
def verify (scope source : Name) (input out : System.FilePath) : MetaM Unit := do
  let a ← prepare scope source
  IO.FS.writeFile out (← receipt a source)
  for (target, file) in targets do
    let bytes ← IO.FS.readBinFile (input / file)
    certifyBytes source a target (bytes.data.toList.map UInt8.toNat)

end ProofScript.ArtifactPipeline
