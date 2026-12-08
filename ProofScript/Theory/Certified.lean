import ProofScript.Theory.C11
import ProofScript.Theory.ES2025
import ProofScript.Theory.Wasm1

namespace ProofScript.Certified

/-! C11 canonical AST translation via a syntax-only continuation.
Pure let substitution may duplicate expressions but cannot duplicate effects.
The target continuation is not executed by the compiler. -/
abbrev cTy : Core.Ty → C11.CType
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
    have hg : cGood (cExtend σ x) (.cons (Core.eval a env) env) ρ := by
      intro t v
      cases v with
      | here => exact hx
      | there v => exact hs v
    exact ihB (.cons (Core.eval a env) env) (cExtend σ x) hg k out hk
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
    change C11.eval x ρ = C11.boolFlag (Core.eval a env) at hx
    change C11.castBool (C11.lnot (C11.eval x ρ)) = C11.boolFlag (!(Core.eval a env))
    rw [hx]
    exact C11.not_bridge (Core.eval a env)
  | add a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change C11.eval x ρ = C11.encodeWord (Core.eval a env) at hx
    change C11.eval y ρ = C11.encodeWord (Core.eval b env) at hy
    change C11.add32 (C11.eval x ρ) (C11.eval y ρ) = C11.encodeWord (Core.eval a env + Core.eval b env)
    rw [hx, hy]
    exact C11.add_bridge (Core.eval a env) (Core.eval b env)
  | sub a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change C11.eval x ρ = C11.encodeWord (Core.eval a env) at hx
    change C11.eval y ρ = C11.encodeWord (Core.eval b env) at hy
    change C11.sub32 (C11.eval x ρ) (C11.eval y ρ) = C11.encodeWord (Core.eval a env - Core.eval b env)
    rw [hx, hy]
    exact C11.sub_bridge (Core.eval a env) (Core.eval b env)
  | eqWord a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change C11.eval x ρ = C11.encodeWord (Core.eval a env) at hx
    change C11.eval y ρ = C11.encodeWord (Core.eval b env) at hy
    change C11.castBool (C11.eq32 (C11.eval x ρ) (C11.eval y ρ)) = C11.boolFlag (Core.wordEq (Core.eval a env) (Core.eval b env))
    rw [hx, hy]
    exact C11.eq_bridge (Core.eval a env) (Core.eval b env)
  | ult a b ihA ihB =>
    intro env σ hs k out hk
    simp only [cCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change C11.eval x ρ = C11.encodeWord (Core.eval a env) at hx
    change C11.eval y ρ = C11.encodeWord (Core.eval b env) at hy
    change C11.castBool (C11.lt32 (C11.eval x ρ) (C11.eval y ρ)) = C11.boolFlag (Core.wordLt (Core.eval a env) (Core.eval b env))
    rw [hx, hy]
    exact C11.lt_bridge (Core.eval a env) (Core.eval b env)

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
abbrev jTy : Core.Ty → ES2025.JType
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
    have hg : jGood (jExtend σ x) (.cons (Core.eval a env) env) ρ := by
      intro t v
      cases v with
      | here => exact hx
      | there v => exact hs v
    exact ihB (.cons (Core.eval a env) env) (jExtend σ x) hg k out hk
  | branch c a b ihC ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihC env σ hs _ out
    intro x hx
    change ES2025.eval x ρ = Core.eval c env at hx
    cases hc : Core.eval c env with
    | false =>
      simp [ES2025.execute, hx, hc]
      apply ihB env σ hs k out
      intro y hy
      apply hk
      simpa [Core.eval, hc] using hy
    | true =>
      simp [ES2025.execute, hx, hc]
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
    change ES2025.eval x ρ = Core.eval a env at hx
    change ES2025.notBool (ES2025.eval x ρ) = !(Core.eval a env)
    rw [hx]
    exact ES2025.not_bridge (Core.eval a env)
  | add a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change ES2025.eval x ρ = ES2025.encodeWord (Core.eval a env) at hx
    change ES2025.eval y ρ = ES2025.encodeWord (Core.eval b env) at hy
    change ES2025.unsignedShiftZero (ES2025.numberAdd (ES2025.eval x ρ) (ES2025.eval y ρ)) = ES2025.encodeWord (Core.eval a env + Core.eval b env)
    rw [hx, hy]
    exact ES2025.add_bridge (Core.eval a env) (Core.eval b env)
  | sub a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change ES2025.eval x ρ = ES2025.encodeWord (Core.eval a env) at hx
    change ES2025.eval y ρ = ES2025.encodeWord (Core.eval b env) at hy
    change ES2025.unsignedShiftZero (ES2025.numberSub (ES2025.eval x ρ) (ES2025.eval y ρ)) = ES2025.encodeWord (Core.eval a env - Core.eval b env)
    rw [hx, hy]
    exact ES2025.sub_bridge (Core.eval a env) (Core.eval b env)
  | eqWord a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change ES2025.eval x ρ = ES2025.encodeWord (Core.eval a env) at hx
    change ES2025.eval y ρ = ES2025.encodeWord (Core.eval b env) at hy
    change ES2025.eqNumber (ES2025.eval x ρ) (ES2025.eval y ρ) = Core.wordEq (Core.eval a env) (Core.eval b env)
    rw [hx, hy]
    exact ES2025.eq_bridge (Core.eval a env) (Core.eval b env)
  | ult a b ihA ihB =>
    intro env σ hs k out hk
    simp only [jCompile]
    apply ihA env σ hs _ out
    intro x hx
    apply ihB env σ hs _ out
    intro y hy
    apply hk
    change ES2025.eval x ρ = ES2025.encodeWord (Core.eval a env) at hx
    change ES2025.eval y ρ = ES2025.encodeWord (Core.eval b env) at hy
    change ES2025.ltNumber (ES2025.eval x ρ) (ES2025.eval y ρ) = Core.wordLt (Core.eval a env) (Core.eval b env)
    rw [hx, hy]
    exact ES2025.lt_bridge (Core.eval a env) (Core.eval b env)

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


/-! Wasm translation with a syntax-only substitution into stack code.
All internal values occupy one i32 slot; Unit is zero internally and
discarded at the function result boundary. Inlining pure total let bindings
avoids allocating mutable scratch locals; parameter frame is read-only. -/
def wEncode : (t : Core.Ty) → Core.Val t → Wasm1.I32
  | .bool, b => Wasm1.truth b
  | .word, w => Wasm1.encodeWord w
  | .unit, _ => Wasm1.bits 0

abbrev wSub (Γ : List Core.Ty) (n : Nat) :=
  ∀ {t}, Core.Var Γ t → (h : Nat) → Wasm1.Code n h (h+1)

def wExtend (σ : wSub Γ n) (x : ∀ h, Wasm1.Code n h (h+1)) : wSub (a :: Γ) n :=
  fun {_} v => match v with
    | .here => x
    | .there v => σ v

def wIndex : Core.Var Γ t → Fin Γ.length
  | .here => 0
  | .there v => (wIndex v).succ

def wEnv : Core.Env Γ → Wasm1.Locals Γ.length
  | .nil => fun i => Fin.elim0 i
  | .cons (t := t) v rest => Fin.cases (wEncode t v) (wEnv rest)

theorem w_lookup (v : Core.Var Γ t) (env : Core.Env Γ) :
    wEnv env (wIndex v) = wEncode t (Core.lookup v env) := by
  induction v with
  | here => cases env; rfl
  | there v ih => cases env with | cons x rest => exact ih rest

def wCompile (e : Core.Term Γ t) (σ : wSub Γ n) (h : Nat) : Wasm1.Code n h (h+1) :=
  match e with
  | .var v => σ v h
  | .boolean b => .single (.const (wEncode .bool b))
  | .word w => .single (.const (wEncode .word w))
  | .unit => .single (.const (wEncode .unit ()))
  | .bind a b => wCompile b (wExtend σ (fun k => wCompile a σ k)) h
  | .branch c a b => .seq (wCompile c σ h) (.ifOne (wCompile a σ 0) (wCompile b σ 0))
  | .bnot a => .seq (wCompile a σ h) (.single .eqz)
  | .add a b => .seq (wCompile a σ h) (.seq (wCompile b σ (h+1)) (.single .add))
  | .sub a b => .seq (wCompile a σ h) (.seq (wCompile b σ (h+1)) (.single .sub))
  | .eqWord a b => .seq (wCompile a σ h) (.seq (wCompile b σ (h+1)) (.single .eq))
  | .ult a b => .seq (wCompile a σ h) (.seq (wCompile b σ (h+1)) (.single .ltU))
termination_by structural e

def wGood (σ : wSub Γ n) (env : Core.Env Γ) (l : Wasm1.Locals n) : Prop :=
  ∀ {t} (v : Core.Var Γ t) (h : Nat) (s : Wasm1.Stack h),
    Wasm1.exec (σ v h) (l,s) = (l,.push (wEncode t (Core.lookup v env)) s)

theorem w_stack_correct (e : Core.Term Γ t) (l : Wasm1.Locals n)
    (env : Core.Env Γ) (σ : wSub Γ n) (hs : wGood σ env l)
    (h : Nat) (s : Wasm1.Stack h) :
    Wasm1.exec (wCompile e σ h) (l,s) = (l,.push (wEncode t (Core.eval e env)) s) := by
  revert env σ hs h s
  induction e with
  | var v =>
    intro env σ hs h s
    exact hs v h s
  | boolean b => intros; rfl
  | word w => intros; rfl
  | unit => intros; rfl
  | bind a b ihA ihB =>
    intro env σ hs h s
    simp only [wCompile, Core.eval]
    have hg : wGood (wExtend σ (fun k => wCompile a σ k)) (.cons (Core.eval a env) env) l := by
      intro t v k st
      cases v with
      | here => exact ihA env σ hs k st
      | there v => exact hs v k st
    exact ihB (.cons (Core.eval a env) env) (wExtend σ (fun k => wCompile a σ k)) hg h s
  | branch c a b ihC ihA ihB =>
    intro env σ hs h s
    simp only [wCompile, Wasm1.exec]
    rw [ihC env σ hs h s]
    simp only [Wasm1.top, Wasm1.pop, wEncode, Wasm1.condition_bridge]
    cases hc : Core.eval c env with
    | false => simp [hc, ihB env σ hs 0 .nil, Wasm1.attach1, Wasm1.top, Core.eval] <;> rfl
    | true => simp [hc, ihA env σ hs 0 .nil, Wasm1.attach1, Wasm1.top, Core.eval] <;> rfl
  | bnot a ih =>
    intro env σ hs h s
    simp only [wCompile, Wasm1.exec]
    rw [ih env σ hs h s]
    simp [Wasm1.exec, Wasm1.step, Wasm1.top, Wasm1.pop, wEncode, Core.eval, Wasm1.not_bridge]
  | add a b ihA ihB =>
    intro env σ hs h s
    simp only [wCompile, Wasm1.exec]
    rw [ihA env σ hs h s, ihB env σ hs (h+1) _]
    simp [Wasm1.exec, Wasm1.step, Wasm1.binary, Wasm1.top, Wasm1.pop, wEncode, Core.eval, Wasm1.add_bridge]
  | sub a b ihA ihB =>
    intro env σ hs h s
    simp only [wCompile, Wasm1.exec]
    rw [ihA env σ hs h s, ihB env σ hs (h+1) _]
    simp [Wasm1.exec, Wasm1.step, Wasm1.binary, Wasm1.top, Wasm1.pop, wEncode, Core.eval, Wasm1.sub_bridge]
  | eqWord a b ihA ihB =>
    intro env σ hs h s
    simp only [wCompile, Wasm1.exec]
    rw [ihA env σ hs h s, ihB env σ hs (h+1) _]
    simp [Wasm1.exec, Wasm1.step, Wasm1.binary, Wasm1.top, Wasm1.pop, wEncode, Core.eval, Wasm1.eq_bridge]
  | ult a b ihA ihB =>
    intro env σ hs h s
    simp only [wCompile, Wasm1.exec]
    rw [ihA env σ hs h s, ihB env σ hs (h+1) _]
    simp [Wasm1.exec, Wasm1.step, Wasm1.binary, Wasm1.top, Wasm1.pop, wEncode, Core.eval, Wasm1.lt_bridge]

def wInput (v : Core.Var Γ t) (h : Nat) : Wasm1.Code Γ.length h (h+1) :=
  .single (.get (wIndex v))

theorem w_input_good (env : Core.Env Γ) : wGood wInput env (wEnv env) := by
  intro t v h s
  simp [wInput, Wasm1.exec, Wasm1.step, w_lookup]

def wArity : Core.Ty → Nat
  | .unit => 0
  | .bool | .word => 1

def wResult : (t : Core.Ty) → Core.Val t → Wasm1.Stack (wArity t)
  | .unit, _ => .nil
  | .bool, b => .push (wEncode .bool b) .nil
  | .word, w => .push (wEncode .word w) .nil

def wProgram : {t : Core.Ty} → Core.Term Γ t → Wasm1.Code Γ.length 0 (wArity t)
  | .unit, e => .seq (wCompile e wInput 0) (.single .drop)
  | .bool, e => wCompile e wInput 0
  | .word, e => wCompile e wInput 0

theorem w_correct (e : Core.Term Γ t) (env : Core.Env Γ) :
    Wasm1.exec (wProgram e) (wEnv env,.nil) = (wEnv env,wResult t (Core.eval e env)) := by
  have hc := w_stack_correct e (wEnv env) env wInput (w_input_good env) 0 .nil
  cases t with
  | bool => exact hc
  | word => exact hc
  | unit =>
    simp only [wProgram, Wasm1.exec]
    rw [hc]
    rfl

theorem w_all_runs (e : Core.Term Γ t) (env : Core.Env Γ) (r : Wasm1.State Γ.length (wArity t)) :
    Wasm1.Runs (wProgram e) (wEnv env,.nil) r ↔ r = (wEnv env,wResult t (Core.eval e env)) := by
  constructor
  · intro h
    exact (Wasm1.runs_sound h).symm.trans (w_correct e env)
  · intro h
    rw [h, ← w_correct e env]
    exact Wasm1.runs_complete _ _

theorem w_defined (e : Core.Term Γ t) (env : Core.Env Γ) :
    Theory.HasBehavior (Wasm1.behavior (wProgram e) (wEnv env,.nil)) ∧
    Theory.MustReturn (Wasm1.behavior (wProgram e) (wEnv env,.nil)) ∧
    Theory.AllDefined (Wasm1.behavior (wProgram e) (wEnv env,.nil)) :=
  Wasm1.behavior_defined _ _

end ProofScript.Certified
