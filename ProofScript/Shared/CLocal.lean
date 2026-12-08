import ProofScript.Shared.Block
import ProofScript.Theory.Certified

/-! I2a C11 structured local-block candidate. The primitive expression
semantics is the independently defined, approved target semantics. A bind
consumes the value returned by its RHS block exactly once, not a substituted
expression or continuation. This model does not yet certify concrete text,
name allocation, or external parsers. -/
namespace ProofScript.Shared.CLocal
open Core Certified

inductive Local : List C11.CType → C11.CType → Type where
  | ret : C11.Expr Γ t → Local Γ t
  | bind : Local Γ a → Local (a :: Γ) b → Local Γ b
  | branch : C11.Expr Γ .bool → Local Γ t → Local Γ t → Local Γ t

def execute : Local Γ t → C11.Env Γ → C11.Value t
  | .ret e, ρ => C11.eval e ρ
  | .bind a b, ρ => execute b (.cons (execute a ρ) ρ)
  | .branch c l r, ρ => if C11.truth (C11.eval c ρ) then execute l ρ else execute r ρ

inductive Runs : {Γ : List C11.CType} → {t : C11.CType} →
    C11.Env Γ → Local Γ t → C11.Value t → Prop where
  | ret (ρ : C11.Env Γ) (e : C11.Expr Γ t) :
      Runs ρ (.ret e) (C11.eval e ρ)
  | bind {ρ : C11.Env Γ} {a : Local Γ s} {b : Local (s :: Γ) t}
      {v : C11.Value s} {out : C11.Value t} :
      Runs ρ a v → Runs (.cons v ρ) b out → Runs ρ (.bind a b) out
  | yes {ρ : C11.Env Γ} {c : C11.Expr Γ .bool} {l r : Local Γ t}
      {v : C11.Value t} :
      C11.truth (C11.eval c ρ) = true → Runs ρ l v → Runs ρ (.branch c l r) v
  | no {ρ : C11.Env Γ} {c : C11.Expr Γ .bool} {l r : Local Γ t}
      {v : C11.Value t} :
      C11.truth (C11.eval c ρ) = false → Runs ρ r v → Runs ρ (.branch c l r) v

theorem runs_sound {ρ : C11.Env Γ} {b : Local Γ t} {v : C11.Value t}
    (h : Runs ρ b v) : execute b ρ = v := by
  induction h <;> simp_all [execute] <;> try rfl

theorem runs_complete (b : Local Γ t) (ρ : C11.Env Γ) :
    Runs ρ b (execute b ρ) := by
  revert ρ
  induction b with
  | ret e => intro ρ; exact Runs.ret ρ e
  | bind a b ihA ihB =>
    intro ρ
    exact Runs.bind (ihA ρ) (ihB (.cons (execute a ρ) ρ))
  | branch c l r ihL ihR =>
    intro ρ
    cases hc : C11.truth (C11.eval c ρ) with
    | false => simpa [execute, hc] using (Runs.no (l := l) hc (ihR ρ))
    | true => simpa [execute, hc] using (Runs.yes (r := r) hc (ihL ρ))

theorem runs_iff (b : Local Γ t) (ρ : C11.Env Γ) (v : C11.Value t) :
    Runs ρ b v ↔ execute b ρ = v := by
  constructor
  · exact runs_sound
  · intro h
    rw [← h]
    exact runs_complete b ρ

def atom : Atom Γ t → C11.Expr (Γ.map cTy) (cTy t)
  | .var v => .var (cVar v)
  | .lit v => .lit (cEncode _ v)

theorem atom_correct (a : Atom Γ t) (env : Env Γ) :
    C11.eval (atom a) (cEnv env) = cEncode t (atomEval a env) := by
  cases a with
  | var v => exact c_lookup v env
  | lit v => rfl

def prim : Prim Γ t → C11.Expr (Γ.map cTy) (cTy t)
  | .bnot a => .toBool (.lnot (atom a))
  | .add a b => .add32 (atom a) (atom b)
  | .sub a b => .sub32 (atom a) (atom b)
  | .eqWord a b => .toBool (.eq32 (atom a) (atom b))
  | .ult a b => .toBool (.lt32 (atom a) (atom b))

theorem prim_correct (p : Prim Γ t) (env : Env Γ) :
    C11.eval (prim p) (cEnv env) = cEncode t (primEval p env) := by
  cases p with
  | bnot a =>
    simp only [prim, C11.eval, atom_correct, primEval, cEncode]
    exact C11.not_bridge (atomEval a env)
  | add a b =>
    simp only [prim, C11.eval, atom_correct, primEval, cEncode]
    exact C11.add_bridge (atomEval a env) (atomEval b env)
  | sub a b =>
    simp only [prim, C11.eval, atom_correct, primEval, cEncode]
    exact C11.sub_bridge (atomEval a env) (atomEval b env)
  | eqWord a b =>
    simp only [prim, C11.eval, atom_correct, primEval, cEncode]
    exact C11.eq_bridge (atomEval a env) (atomEval b env)
  | ult a b =>
    simp only [prim, C11.eval, atom_correct, primEval, cEncode]
    exact C11.lt_bridge (atomEval a env) (atomEval b env)

def lower : Block Γ t → Local (Γ.map cTy) (cTy t)
  | .ret a => .ret (atom a)
  | .op p => .ret (prim p)
  | .bind a b => .bind (lower a) (lower b)
  | .branch c l r => .branch (atom c) (lower l) (lower r)

theorem lower_correct (b : Block Γ t) (env : Env Γ) :
    execute (lower b) (cEnv env) = cEncode t (Shared.run b env) := by
  revert env
  induction b with
  | ret a => intro env; exact atom_correct a env
  | op p => intro env; exact prim_correct p env
  | bind a b ihA ihB =>
    intro env
    simp only [lower, execute, Shared.run]
    rw [ihA env]
    exact ihB (.cons (Shared.run a env) env)
  | branch c l r ihL ihR =>
    intro env
    simp only [lower, execute, Shared.run, atom_correct]
    simp only [cEncode, C11.truth_boolFlag]
    rw [ihL env, ihR env]
    cases atomEval c env <;> rfl

def program (e : Term Γ t) : Local (Γ.map cTy) (cTy t) :=
  lower (Shared.compile e)

theorem program_correct (e : Term Γ t) (env : Env Γ) :
    execute (program e) (cEnv env) = cEncode t (Core.eval e env) := by
  rw [program, lower_correct, Shared.compile_correct]

theorem program_all_runs (e : Term Γ t) (env : Env Γ) (v : C11.Value (cTy t)) :
    Runs (cEnv env) (program e) v ↔ cEncode t (Core.eval e env) = v := by
  rw [runs_iff, program_correct]

theorem program_defined (e : Term Γ t) (env : Env Γ) :
    Runs (cEnv env) (program e) (cEncode t (Core.eval e env)) :=
  (program_all_runs e env _).mpr rfl

theorem program_decoded (e : Term Γ t) (env : Env Γ)
    (v : C11.Value (cTy t)) (h : Runs (cEnv env) (program e) v) :
    cDecode t v = some (Core.eval e env) := by
  rw [← (program_all_runs e env v).mp h]
  exact c_decode_roundtrip t _

end ProofScript.Shared.CLocal
