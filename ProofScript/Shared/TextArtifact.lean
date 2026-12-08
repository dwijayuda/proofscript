import ProofScript.Shared.CLocal
import ProofScript.Shared.JLocal
import ProofScript.Theory.Artifact

/-! Canonical structured textual lowering candidate. Existing target
expressions, ABI header and ordered parameter names are unchanged.
The new block printer separates source variables xN from result slots rN.
A RHS runs in an inner lexical scope; its result is assigned before
introducing the source binding, so RHS shadowing cannot hide the destination.
Sibling branches may reuse lexical names, but never duplicate the continuation.

As with the original scalar textual profile, external parser agreement is
an explicit hypothesis. This is not a proof of a full C/JS parser or native
compiler. A separate name/definite-assignment model and proof remains a gate.
-/
namespace ProofScript.Shared.TextArtifact
open Core Certified Artifact

def resultName (depth : Nat) : String := "r" ++ toString depth

def cBlock : CLocal.Local Γ t → String → Nat → String
  | .ret e, dst, _ => dst ++ " = " ++ cExpr e ++ ";\n"
  | .bind (a := a) rhs rest, dst, depth =>
    "{\n" ++ cTypeName a ++ " " ++ resultName depth ++ ";\n{\n" ++
      cBlock rhs (resultName depth) (depth+1) ++ "}\n" ++
      cTypeName a ++ " " ++ ident Γ.length ++ " = " ++ resultName depth ++ ";\n" ++
      cBlock rest dst (depth+1) ++ "}\n"
  | .branch c l r, dst, depth =>
    "if (" ++ cExpr c ++ ") {\n" ++ cBlock l dst (depth+1) ++
      "} else {\n" ++ cBlock r dst (depth+1) ++ "}\n"

def jBlock : JLocal.Local Γ t → String → Nat → String
  | .ret e, dst, _ => dst ++ " = " ++ jExpr e ++ ";\n"
  | .bind rhs rest, dst, depth =>
    "{\nlet " ++ resultName depth ++ ";\n{\n" ++
      jBlock rhs (resultName depth) (depth+1) ++ "}\n" ++
      "const " ++ ident Γ.length ++ " = " ++ resultName depth ++ ";\n" ++
      jBlock rest dst (depth+1) ++ "}\n"
  | .branch c l r, dst, depth =>
    "if (" ++ jExpr c ++ ") {\n" ++ jBlock l dst (depth+1) ++
      "} else {\n" ++ jBlock r dst (depth+1) ++ "}\n"

def cFile (p : CLocal.Local Γ t) : Bytes :=
  textBytes (cHeader ++ cTypeName t ++ " ps_run(" ++
    (if Γ.isEmpty then "void" else String.intercalate ", " (cParams Γ)) ++ ") {\n" ++
    cTypeName t ++ " r0;\n" ++ cBlock p "r0" 1 ++ "return r0;\n}\n")

def jFile (p : JLocal.Local Γ t) : Bytes :=
  textBytes ("export function ps_run(" ++ String.intercalate ", " (jParams Γ) ++
    ") {\nlet r0;\n" ++ jBlock p "r0" 1 ++ "return r0;\n}\n")

def cBytes (e : Term Γ t) : Bytes := cFile (CLocal.program e)
def jBytes (e : Term Γ t) : Bytes := jFile (JLocal.program e)

def checkC (e : Term Γ t) (observed : Bytes) : Bool :=
  Shared.preflight e && observed.length <= 65536 && observed == cBytes e
def checkJ (e : Term Γ t) (observed : Bytes) : Bool :=
  Shared.preflight e && observed.length <= 65536 && observed == jBytes e

theorem check_c_sound (e : Term Γ t) (observed : Bytes) (h : checkC e observed = true) :
    Shared.preflight e = true ∧ observed = cBytes e := by
  simp [checkC] at h
  exact ⟨h.1.1,h.2⟩

theorem check_j_sound (e : Term Γ t) (observed : Bytes) (h : checkJ e observed = true) :
    Shared.preflight e = true ∧ observed = jBytes e := by
  simp [checkJ] at h
  exact ⟨h.1.1,h.2⟩

theorem c_parser_conditional (e : Term Γ t) (observed : Bytes)
    (parse : Bytes → Option (CLocal.Local (Γ.map cTy) (cTy t)))
    (canonical : parse (cBytes e) = some (CLocal.program e))
    (h : checkC e observed = true) :
    parse observed = some (CLocal.program e) := by
  rw [(check_c_sound e observed h).2]
  exact canonical

theorem j_parser_conditional (e : Term Γ t) (observed : Bytes)
    (parse : Bytes → Option (JLocal.Local (Γ.map jTy) (jTy t)))
    (canonical : parse (jBytes e) = some (JLocal.program e))
    (h : checkJ e observed = true) :
    parse observed = some (JLocal.program e) := by
  rw [(check_j_sound e observed h).2]
  exact canonical

theorem c_checked_source (e : Term Γ t) (observed : Bytes)
    (parse : Bytes → Option (CLocal.Local (Γ.map cTy) (cTy t)))
    (canonical : parse (cBytes e) = some (CLocal.program e))
    (h : checkC e observed = true)
    {D : Type} {source : D → Val t} {enc : D → Env Γ}
    (corr : Corresponds source enc e) :
    parse observed = some (CLocal.program e) ∧
    (∀ d, ∃ v, CLocal.Runs (cEnv (enc d)) (CLocal.program e) v) ∧
    ∀ d v, CLocal.Runs (cEnv (enc d)) (CLocal.program e) v →
      cDecode t v = some (source d) := by
  refine ⟨c_parser_conditional e observed parse canonical h,
    fun d => ⟨_,CLocal.program_defined e (enc d)⟩, ?_⟩
  intro d v hv
  rw [← corr d]
  exact CLocal.program_decoded e (enc d) v hv

theorem j_checked_source (e : Term Γ t) (observed : Bytes)
    (parse : Bytes → Option (JLocal.Local (Γ.map jTy) (jTy t)))
    (canonical : parse (jBytes e) = some (JLocal.program e))
    (h : checkJ e observed = true)
    {D : Type} {source : D → Val t} {enc : D → Env Γ}
    (corr : Corresponds source enc e) :
    parse observed = some (JLocal.program e) ∧
    (∀ d, ∃ v, JLocal.Runs (jEnv (enc d)) (JLocal.program e) v) ∧
    ∀ d v, JLocal.Runs (jEnv (enc d)) (JLocal.program e) v →
      jDecode t v = some (source d) := by
  refine ⟨j_parser_conditional e observed parse canonical h,
    fun d => ⟨_,JLocal.program_defined e (enc d)⟩, ?_⟩
  intro d v hv
  rw [← corr d]
  exact JLocal.program_decoded e (enc d) v hv

end ProofScript.Shared.TextArtifact
