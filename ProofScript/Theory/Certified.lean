import ProofScript.Theory.C11
import ProofScript.Theory.ES2025
import ProofScript.Theory.Wasm1

namespace ProofScript.Certified

/-! C11 canonical AST translation via a syntax-only continuation.
Pure let substitution may duplicate expressions but cannot duplicate effects.
The target continuation is not executed by the compiler. -/
def cTy : Core.Ty → C11.CType
  | .bool => .bool
  | .word => .u32
  | .unit => .u32
def cEncode : (t : Core.Ty) → Core.Val t → C11.Value (cTy t)
  | .bool, b => C11.boolFlag b
  | .word, w => C11.encodeWord w
  | .unit, _ => C11.unitValue

abbrev cSub (Γ Δ : List Core.Ty) := ∀ {t}, Core.Var Γ t → C11.Expr (Δ.map cTy) (cTy t)

def cExtend (σ : cSub Γ Δ) (x : C11.Expr (Δ.map cTy) (cTy a)) : cSub (a :: Γ) Δ :=
  fun {_} v => match v with
    | .here => x
    | .there v => σ v

def cVar : Core.Var Γ t → C11.Var (Γ.map cTy) (cTy t)
  | .here => .here
  | .there v => .there (cVar v)

def cEnv : Core.Env Γ → C11.Env (Γ.map cTy)
  | .nil => .nil
  | .cons (t := t) v rest => .cons (cEncode t v) (cEnv rest)

theorem c_lookup (v : Core.Var Γ t) (env : Core.Env Γ) :
    C11.lookup (cVar v) (cEnv env) = cEncode t (Core.lookup v env) := by
  induction v with
  | here => cases env; rfl
  | there v ih => cases env with | cons x rest => exact ih rest

def cCompile (e : Core.Term Γ t) (σ : cSub Γ Δ)
    (k : C11.Expr (Δ.map cTy) (cTy t) → C11.Body (Δ.map cTy) r) : C11.Body (Δ.map cTy) r :=
  match e with
  | .var v => k (σ v)
  | .boolean b => k (.lit (cEncode .bool b))
  | .word w => k (.lit (cEncode .word w))
  | .unit => k (.lit (cEncode .unit ()))
  | .bind a b => cCompile a σ (fun x => cCompile b (cExtend σ x) k)
  | .branch c a b => cCompile c σ (fun x => .branch x (cCompile a σ k) (cCompile b σ k))
  | .bnot a => cCompile a σ (fun x => k (.toBool (.lnot x)))
  | .add a b => cCompile a σ (fun x => cCompile b σ (fun y => k (.add32 x y)))
  | .sub a b => cCompile a σ (fun x => cCompile b σ (fun y => k (.sub32 x y)))
  | .eqWord a b => cCompile a σ (fun x => cCompile b σ (fun y => k (.toBool (.eq32 x y))))
  | .ult a b => cCompile a σ (fun x => cCompile b σ (fun y => k (.toBool (.lt32 x y))))
termination_by structural e

def cGood (σ : cSub Γ Δ) (env : Core.Env Γ) (ρ : C11.Env (Δ.map cTy)) : Prop :=
  ∀ {t} (v : Core.Var Γ t), C11.eval (σ v) ρ = cEncode t (Core.lookup v env)

theorem c_cps_correct (e : Core.Term Γ t) (ρ : C11.Env (Δ.map cTy))
    (env : Core.Env Γ) (σ : cSub Γ Δ) (hs : cGood σ env ρ)
    (k : C11.Expr (Δ.map cTy) (cTy t) → C11.Body (Δ.map cTy) r)
    (out : C11.Value r)
    (hk : ∀ x, C11.eval x ρ = cEncode t (Core.eval e env) → C11.execute (k x) ρ = out) :
    C11.execute (cCompile e σ k) ρ = out := by
  revert env σ hs k out
  induction e with
  | var v =>
    intro env σ hs k out hk
    exact hk _ (hs v)
  | boolean b =>
    intro env σ hs k out hk
    exact hk _ rfl
  | word w =>
    intro env σ hs k out hk
    exact hk _ rfl
  | unit =>
    intro env σ hs k out hk
    exact hk _ rfl
  | bind a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB (.cons (Core.eval a env) env) (cExtend σ x) ?_ k out
    · intro t v
      cases v with
      | here => exact hx
      | there v => exact hs v
    · exact hk
  | branch c a b ihC ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihC env σ hs _ out
    intro x hx
    cases hc : Core.eval c env with
    | false =>
      simp [C11.execute, hx, cEncode, C11.truth_boolFlag, hc]
      apply ihB env σ hs k out
      intro y hy
      apply hk
      simpa [Core.eval, hc] using hy
    | true =>
      simp [C11.execute, hx, cEncode, C11.truth_boolFlag, hc]
      apply ihA env σ hs k out
      intro y hy
      apply hk
      simpa [Core.eval, hc] using hy
  | bnot a ih =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ih env σ hs _ out
    intro x hx
    apply hk
    simp [C11.eval, hx, cEncode, Core.eval, C11.not_bridge]
  | add a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [C11.eval, hx, hy, cEncode, Core.eval, C11.add_bridge]
  | sub a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [C11.eval, hx, hy, cEncode, Core.eval, C11.sub_bridge]
  | eqWord a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [C11.eval, hx, hy, cEncode, Core.eval, C11.eq_bridge]
  | ult a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [C11.eval, hx, hy, cEncode, Core.eval, C11.lt_bridge]

def cProgram (e : Core.Term Γ t) : C11.Body (Γ.map cTy) (cTy t) :=
  cCompile e (fun v => .var (cVar v)) .ret

theorem c_correct (e : Core.Term Γ t) (env : Core.Env Γ) :
    C11.execute (cProgram e) (cEnv env) = cEncode t (Core.eval e env) := by
  apply c_cps_correct e (cEnv env) env
  · intro t v
    exact c_lookup v env
  · intro x hx
    exact hx

theorem c_all_runs (e : Core.Term Γ t) (env : Core.Env Γ) (v : C11.Value (cTy t)) :
    C11.Runs (cEnv env) (cProgram e) v ↔ v = cEncode t (Core.eval e env) := by
  constructor
  · intro h
    exact (C11.runs_sound h).symm.trans (c_correct e env)
  · intro h
    rw [h, ← c_correct e env]
    exact C11.runs_complete _ _

theorem c_defined (e : Core.Term Γ t) (env : Core.Env Γ) :
    Theory.HasBehavior (C11.behavior (cProgram e) (cEnv env)) ∧
    Theory.MustReturn (C11.behavior (cProgram e) (cEnv env)) ∧
    Theory.AllDefined (C11.behavior (cProgram e) (cEnv env)) :=
  C11.behavior_defined _ _

/-! ES2025 canonical AST translation via a syntax-only continuation.
Pure let substitution may duplicate expressions but cannot duplicate effects.
The target continuation is not executed by the compiler. -/
def jTy : Core.Ty → ES2025.JType
  | .bool => .bool
  | .word => .word
  | .unit => .unit
def jEncode : (t : Core.Ty) → Core.Val t → ES2025.Value (jTy t)
  | .bool, b => b
  | .word, w => ES2025.encodeWord w
  | .unit, _ => .null

abbrev jSub (Γ Δ : List Core.Ty) := ∀ {t}, Core.Var Γ t → ES2025.Expr (Δ.map jTy) (jTy t)

def jExtend (σ : jSub Γ Δ) (x : ES2025.Expr (Δ.map jTy) (jTy a)) : jSub (a :: Γ) Δ :=
  fun {_} v => match v with
    | .here => x
    | .there v => σ v

def jVar : Core.Var Γ t → ES2025.Var (Γ.map jTy) (jTy t)
  | .here => .here
  | .there v => .there (jVar v)

def jEnv : Core.Env Γ → ES2025.Env (Γ.map jTy)
  | .nil => .nil
  | .cons (t := t) v rest => .cons (jEncode t v) (jEnv rest)

theorem j_lookup (v : Core.Var Γ t) (env : Core.Env Γ) :
    ES2025.lookup (jVar v) (jEnv env) = jEncode t (Core.lookup v env) := by
  induction v with
  | here => cases env; rfl
  | there v ih => cases env with | cons x rest => exact ih rest

def jCompile (e : Core.Term Γ t) (σ : jSub Γ Δ)
    (k : ES2025.Expr (Δ.map jTy) (jTy t) → ES2025.Body (Δ.map jTy) r) : ES2025.Body (Δ.map jTy) r :=
  match e with
  | .var v => k (σ v)
  | .boolean b => k (.lit (jEncode .bool b))
  | .word w => k (.lit (jEncode .word w))
  | .unit => k (.lit (jEncode .unit ()))
  | .bind a b => jCompile a σ (fun x => jCompile b (jExtend σ x) k)
  | .branch c a b => jCompile c σ (fun x => .branch x (jCompile a σ k) (jCompile b σ k))
  | .bnot a => jCompile a σ (fun x => k (.not x))
  | .add a b => jCompile a σ (fun x => jCompile b σ (fun y => k (.shiftZero (.plus x y))))
  | .sub a b => jCompile a σ (fun x => jCompile b σ (fun y => k (.shiftZero (.minus x y))))
  | .eqWord a b => jCompile a σ (fun x => jCompile b σ (fun y => k (.strictEq x y)))
  | .ult a b => jCompile a σ (fun x => jCompile b σ (fun y => k (.less x y)))
termination_by structural e

def jGood (σ : jSub Γ Δ) (env : Core.Env Γ) (ρ : ES2025.Env (Δ.map jTy)) : Prop :=
  ∀ {t} (v : Core.Var Γ t), ES2025.eval (σ v) ρ = jEncode t (Core.lookup v env)

theorem j_cps_correct (e : Core.Term Γ t) (ρ : ES2025.Env (Δ.map jTy))
    (env : Core.Env Γ) (σ : jSub Γ Δ) (hs : jGood σ env ρ)
    (k : ES2025.Expr (Δ.map jTy) (jTy t) → ES2025.Body (Δ.map jTy) r)
    (out : ES2025.Value r)
    (hk : ∀ x, ES2025.eval x ρ = jEncode t (Core.eval e env) → ES2025.execute (k x) ρ = out) :
    ES2025.execute (jCompile e σ k) ρ = out := by
  revert env σ hs k out
  induction e with
  | var v =>
    intro env σ hs k out hk
    exact hk _ (hs v)
  | boolean b =>
    intro env σ hs k out hk
    exact hk _ rfl
  | word w =>
    intro env σ hs k out hk
    exact hk _ rfl
  | unit =>
    intro env σ hs k out hk
    exact hk _ rfl
  | bind a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB (.cons (Core.eval a env) env) (jExtend σ x) ?_ k out
    · intro t v
      cases v with
      | here => exact hx
      | there v => exact hs v
    · exact hk
  | branch c a b ihC ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihC env σ hs _ out
    intro x hx
    cases hc : Core.eval c env with
    | false =>
      simp [ES2025.execute, hx, jEncode, hc]
      apply ihB env σ hs k out
      intro y hy
      apply hk
      simpa [Core.eval, hc] using hy
    | true =>
      simp [ES2025.execute, hx, jEncode, hc]
      apply ihA env σ hs k out
      intro y hy
      apply hk
      simpa [Core.eval, hc] using hy
  | bnot a ih =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ih env σ hs _ out
    intro x hx
    apply hk
    simp [ES2025.eval, hx, jEncode, Core.eval, ES2025.not_bridge]
  | add a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [ES2025.eval, hx, hy, jEncode, Core.eval, ES2025.add_bridge]
  | sub a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [ES2025.eval, hx, hy, jEncode, Core.eval, ES2025.sub_bridge]
  | eqWord a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [ES2025.eval, hx, hy, jEncode, Core.eval, ES2025.eq_bridge]
  | ult a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    simp [ES2025.eval, hx, hy, jEncode, Core.eval, ES2025.lt_bridge]

def jProgram (e : Core.Term Γ t) : ES2025.Body (Γ.map jTy) (jTy t) :=
  jCompile e (fun v => .var (jVar v)) .ret

theorem j_correct (e : Core.Term Γ t) (env : Core.Env Γ) :
    ES2025.execute (jProgram e) (jEnv env) = jEncode t (Core.eval e env) := by
  apply j_cps_correct e (jEnv env) env
  · intro t v
    exact j_lookup v env
  · intro x hx
    exact hx

theorem j_all_runs (e : Core.Term Γ t) (env : Core.Env Γ) (v : ES2025.Value (jTy t)) :
    ES2025.Runs (jEnv env) (jProgram e) v ↔ v = jEncode t (Core.eval e env) := by
  constructor
  · intro h
    exact (ES2025.runs_sound h).symm.trans (j_correct e env)
  · intro h
    rw [h, ← j_correct e env]
    exact ES2025.runs_complete _ _

theorem j_defined (e : Core.Term Γ t) (env : Core.Env Γ) :
    Theory.HasBehavior (ES2025.behavior (jProgram e) (jEnv env)) ∧
    Theory.MustReturn (ES2025.behavior (jProgram e) (jEnv env)) ∧
    Theory.AllDefined (ES2025.behavior (jProgram e) (jEnv env)) :=
  ES2025.behavior_defined _ _

end ProofScript.Certified
