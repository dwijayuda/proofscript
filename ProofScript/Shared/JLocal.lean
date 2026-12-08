import ProofScript.Shared.Block
import ProofScript.Theory.Certified

/-! I2a ES2025 structured local-block candidate. The primitive expression
semantics is the independently defined, approved target semantics. A bind
consumes the value returned by its RHS block exactly once, not a substituted
expression or continuation. This model does not yet certify concrete text,
name allocation, or external parsers. -/
namespace ProofScript.Shared.JLocal
open Core Certified

inductive Local : List ES2025.JType → ES2025.JType → Type where
  | ret : ES2025.Expr Γ t → Local Γ t
  | bind : Local Γ a → Local (a :: Γ) b → Local Γ b
  | branch : ES2025.Expr Γ .bool → Local Γ t → Local Γ t → Local Γ t

def execute : Local Γ t → ES2025.Env Γ → ES2025.Value t
  | .ret e, ρ => ES2025.eval e ρ
  | .bind a b, ρ => execute b (.cons (execute a ρ) ρ)
  | .branch c l r, ρ => if (ES2025.eval c ρ : Bool) then execute l ρ else execute r ρ

inductive Runs : {Γ : List ES2025.JType} → {t : ES2025.JType} →
    ES2025.Env Γ → Local Γ t → ES2025.Value t → Prop where
  | ret (ρ : ES2025.Env Γ) (e : ES2025.Expr Γ t) :
      Runs ρ (.ret e) (ES2025.eval e ρ)
  | bind {ρ : ES2025.Env Γ} {a : Local Γ s} {b : Local (s :: Γ) t}
      {v : ES2025.Value s} {out : ES2025.Value t} :
      Runs ρ a v → Runs (.cons v ρ) b out → Runs ρ (.bind a b) out
  | yes {ρ : ES2025.Env Γ} {c : ES2025.Expr Γ .bool} {l r : Local Γ t}
      {v : ES2025.Value t} :
      (ES2025.eval c ρ : Bool) = true → Runs ρ l v → Runs ρ (.branch c l r) v
  | no {ρ : ES2025.Env Γ} {c : ES2025.Expr Γ .bool} {l r : Local Γ t}
      {v : ES2025.Value t} :
      (ES2025.eval c ρ : Bool) = false → Runs ρ r v → Runs ρ (.branch c l r) v

theorem runs_sound {ρ : ES2025.Env Γ} {b : Local Γ t} {v : ES2025.Value t}
    (h : Runs ρ b v) : execute b ρ = v := by
  induction h <;> simp_all [execute] <;> try rfl

theorem runs_complete (b : Local Γ t) (ρ : ES2025.Env Γ) :
    Runs ρ b (execute b ρ) := by
  revert ρ
  induction b with
  | ret e => intro ρ; exact Runs.ret ρ e
  | bind a b ihA ihB =>
    intro ρ
    exact Runs.bind (ihA ρ) (ihB (.cons (execute a ρ) ρ))
  | branch c l r ihL ihR =>
    intro ρ
    cases hc : (ES2025.eval c ρ : Bool) with
    | false => simpa [execute, hc] using (Runs.no (l := l) hc (ihR ρ))
    | true => simpa [execute, hc] using (Runs.yes (r := r) hc (ihL ρ))

theorem runs_iff (b : Local Γ t) (ρ : ES2025.Env Γ) (v : ES2025.Value t) :
    Runs ρ b v ↔ execute b ρ = v := by
  constructor
  · exact runs_sound
  · intro h
    rw [← h]
    exact runs_complete b ρ

def atom : Atom Γ t → ES2025.Expr (Γ.map jTy) (jTy t)
  | .var v => .var (jVar v)
  | .lit v => .lit (jEncode _ v)

theorem atom_correct (a : Atom Γ t) (env : Env Γ) :
    ES2025.eval (atom a) (jEnv env) = jEncode t (atomEval a env) := by
  cases a with
  | var v => exact j_lookup v env
  | lit v => rfl

def prim : Prim Γ t → ES2025.Expr (Γ.map jTy) (jTy t)
  | .bnot a => .not (atom a)
  | .add a b => .shiftZero (.plus (atom a) (atom b))
  | .sub a b => .shiftZero (.minus (atom a) (atom b))
  | .eqWord a b => .strictEq (atom a) (atom b)
  | .ult a b => .less (atom a) (atom b)

theorem prim_correct (p : Prim Γ t) (env : Env Γ) :
    ES2025.eval (prim p) (jEnv env) = jEncode t (primEval p env) := by
  cases p with
  | bnot a =>
    simp only [prim, ES2025.eval, atom_correct, primEval, jEncode]
    exact ES2025.not_bridge (atomEval a env)
  | add a b =>
    simp only [prim, ES2025.eval, atom_correct, primEval, jEncode]
    exact ES2025.add_bridge (atomEval a env) (atomEval b env)
  | sub a b =>
    simp only [prim, ES2025.eval, atom_correct, primEval, jEncode]
    exact ES2025.sub_bridge (atomEval a env) (atomEval b env)
  | eqWord a b =>
    simp only [prim, ES2025.eval, atom_correct, primEval, jEncode]
    exact ES2025.eq_bridge (atomEval a env) (atomEval b env)
  | ult a b =>
    simp only [prim, ES2025.eval, atom_correct, primEval, jEncode]
    exact ES2025.lt_bridge (atomEval a env) (atomEval b env)

def lower : Block Γ t → Local (Γ.map jTy) (jTy t)
  | .ret a => .ret (atom a)
  | .op p => .ret (prim p)
  | .bind a b => .bind (lower a) (lower b)
  | .branch c l r => .branch (atom c) (lower l) (lower r)

theorem lower_correct (b : Block Γ t) (env : Env Γ) :
    execute (lower b) (jEnv env) = jEncode t (Shared.run b env) := by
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
    simp only [jEncode]
    rw [ihL env, ihR env]
    cases atomEval c env <;> rfl

def program (e : Term Γ t) : Local (Γ.map jTy) (jTy t) :=
  lower (Shared.compile e)

theorem program_correct (e : Term Γ t) (env : Env Γ) :
    execute (program e) (jEnv env) = jEncode t (Core.eval e env) := by
  rw [program, lower_correct, Shared.compile_correct]

theorem program_all_runs (e : Term Γ t) (env : Env Γ) (v : ES2025.Value (jTy t)) :
    Runs (jEnv env) (program e) v ↔ jEncode t (Core.eval e env) = v := by
  rw [runs_iff, program_correct]

theorem program_defined (e : Term Γ t) (env : Env Γ) :
    Runs (jEnv env) (program e) (jEncode t (Core.eval e env)) :=
  (program_all_runs e env _).mpr rfl

theorem program_decoded (e : Term Γ t) (env : Env Γ)
    (v : ES2025.Value (jTy t)) (h : Runs (jEnv env) (program e) v) :
    jDecode t v = some (Core.eval e env) := by
  rw [← (program_all_runs e env v).mp h]
  exact j_decode_roundtrip t _

end ProofScript.Shared.JLocal
