import ProofScript.Theory.Core

/-! I2a candidate: intrinsically scoped structured value-producing blocks.
The old Core and canonical backend are unchanged. Every bind evaluates its
RHS once and enters the continuation once. Branch blocks return a value to
the enclosing continuation; there is no syntax-level continuation copying.
This is an additive IR, not yet a C/JS/Wasm artifact certificate. -/
namespace ProofScript.Shared
open Core

inductive Atom : List Ty → Ty → Type where
  | var : Var Γ t → Atom Γ t
  | lit : Val t → Atom Γ t

def atomEval : Atom Γ t → Env Γ → Val t
  | .var v, env => lookup v env
  | .lit v, _ => v

inductive Prim : List Ty → Ty → Type where
  | bnot : Atom Γ .bool → Prim Γ .bool
  | add : Atom Γ .word → Atom Γ .word → Prim Γ .word
  | sub : Atom Γ .word → Atom Γ .word → Prim Γ .word
  | eqWord : Atom Γ .word → Atom Γ .word → Prim Γ .bool
  | ult : Atom Γ .word → Atom Γ .word → Prim Γ .bool

def primEval : Prim Γ t → Env Γ → Val t
  | .bnot a, env => !(atomEval a env)
  | .add a b, env => atomEval a env + atomEval b env
  | .sub a b, env => atomEval a env - atomEval b env
  | .eqWord a b, env => wordEq (atomEval a env) (atomEval b env)
  | .ult a b, env => wordLt (atomEval a env) (atomEval b env)

inductive Block : List Ty → Ty → Type where
  | ret : Atom Γ t → Block Γ t
  | op : Prim Γ t → Block Γ t
  | bind : Block Γ a → Block (a :: Γ) b → Block Γ b
  | branch : Atom Γ .bool → Block Γ t → Block Γ t → Block Γ t

def run : Block Γ t → Env Γ → Val t
  | .ret a, env => atomEval a env
  | .op p, env => primEval p env
  | .bind rhs rest, env => run rest (.cons (run rhs env) env)
  | .branch c yes no, env => if atomEval c env then run yes env else run no env

-- Independent selected-arm relation. No rule permits an unbound read,
-- fallthrough, evaluating both branch bodies or skipping a continuation.
inductive Runs : {Γ : List Ty} → {t : Ty} → Env Γ → Block Γ t → Val t → Prop where
  | ret (env : Env Γ) (a : Atom Γ t) : Runs env (.ret a) (atomEval a env)
  | op (env : Env Γ) (p : Prim Γ t) : Runs env (.op p) (primEval p env)
  | bind {env : Env Γ} {rhs : Block Γ a} {rest : Block (a :: Γ) b}
      {v : Val a} {out : Val b} :
      Runs env rhs v → Runs (.cons v env) rest out → Runs env (.bind rhs rest) out
  | yes {env : Env Γ} {c : Atom Γ .bool} {l r : Block Γ t} {v : Val t} :
      atomEval c env = true → Runs env l v → Runs env (.branch c l r) v
  | no {env : Env Γ} {c : Atom Γ .bool} {l r : Block Γ t} {v : Val t} :
      atomEval c env = false → Runs env r v → Runs env (.branch c l r) v

theorem runs_sound {env : Env Γ} {b : Block Γ t} {v : Val t}
    (h : Runs env b v) : run b env = v := by
  induction h <;> simp_all [run] <;> try rfl

theorem runs_complete (b : Block Γ t) (env : Env Γ) : Runs env b (run b env) := by
  revert env
  induction b with
  | ret a => intro env; exact Runs.ret env a
  | op p => intro env; exact Runs.op env p
  | bind a b ihA ihB =>
    intro env
    exact Runs.bind (ihA env) (ihB (.cons (run a env) env))
  | branch c l r ihL ihR =>
    intro env
    cases hc : atomEval c env with
    | false => simpa [run, hc] using (Runs.no (l := l) hc (ihR env))
    | true => simpa [run, hc] using (Runs.yes (r := r) hc (ihL env))

theorem runs_iff (b : Block Γ t) (env : Env Γ) (v : Val t) :
    Runs env b v ↔ run b env = v := by
  constructor
  · exact runs_sound
  · intro h
    rw [← h]
    exact runs_complete b env

theorem runs_total (b : Block Γ t) (env : Env Γ) : ∃ v, Runs env b v :=
  ⟨run b env, runs_complete b env⟩

theorem runs_deterministic {env : Env Γ} {b : Block Γ t} {v w : Val t}
    (hv : Runs env b v) (hw : Runs env b w) : v = w :=
  (runs_sound hv).symm.trans (runs_sound hw)

abbrev Ren (Γ Δ : List Ty) := ∀ {t}, Var Γ t → Var Δ t

def shift (σ : Ren Γ Δ) : Ren Γ (a :: Δ) := fun v => .there (σ v)

def liftRen (σ : Ren Γ Δ) : Ren (a :: Γ) (a :: Δ) :=
  fun v => match v with
    | .here => .here
    | .there v => .there (σ v)

def Good (σ : Ren Γ Δ) (env : Env Γ) (ρ : Env Δ) : Prop :=
  ∀ {t} (v : Var Γ t), lookup (σ v) ρ = lookup v env

theorem shift_good {σ : Ren Γ Δ} {env : Env Γ} {ρ : Env Δ}
    (h : Good σ env ρ) (v : Val a) :
    Good (shift σ) env (.cons v ρ) := by
  intro t i
  exact h i

theorem lift_good {σ : Ren Γ Δ} {env : Env Γ} {ρ : Env Δ}
    (h : Good σ env ρ) (v : Val a) :
    Good (liftRen σ) (.cons v env) (.cons v ρ) := by
  intro t i
  cases i with
  | here => rfl
  | there i => exact h i

-- A primitive uses atoms only. Both subcomputations bind once; the RHS
-- of the second bind cannot refer to the first result except through its
-- explicitly renamed source variables. The two newest locals are operands.
def lower (e : Term Γ t) (σ : Ren Γ Δ) : Block Δ t :=
  match e with
  | .var v => .ret (.var (σ v))
  | .boolean b => .ret (.lit b)
  | .word w => .ret (.lit w)
  | .unit => .ret (.lit ())
  | .bind a b => .bind (lower a σ) (lower b (liftRen σ))
  | .branch c a b =>
    .bind (lower c σ) (.branch (.var .here) (lower a (shift σ)) (lower b (shift σ)))
  | .bnot a => .bind (lower a σ) (.op (.bnot (.var .here)))
  | .add a b => .bind (lower a σ) (.bind (lower b (shift σ))
      (.op (.add (.var (.there .here)) (.var .here))))
  | .sub a b => .bind (lower a σ) (.bind (lower b (shift σ))
      (.op (.sub (.var (.there .here)) (.var .here))))
  | .eqWord a b => .bind (lower a σ) (.bind (lower b (shift σ))
      (.op (.eqWord (.var (.there .here)) (.var .here))))
  | .ult a b => .bind (lower a σ) (.bind (lower b (shift σ))
      (.op (.ult (.var (.there .here)) (.var .here))))
termination_by structural e

theorem lower_correct (e : Term Γ t) (σ : Ren Γ Δ)
    (env : Env Γ) (ρ : Env Δ) (h : Good σ env ρ) :
    run (lower e σ) ρ = Core.eval e env := by
  revert σ env ρ h
  induction e generalizing Δ with
  | var v =>
    intro σ env ρ h
    exact h v
  | boolean b => intros; rfl
  | word w => intros; rfl
  | unit => intros; rfl
  | bind a b ihA ihB =>
    intro σ env ρ h
    simp only [lower, run, Core.eval]
    rw [ihA σ env ρ h]
    exact ihB (liftRen σ) _ _ (lift_good h _)
  | branch c a b ihC ihA ihB =>
    intro σ env ρ h
    simp only [lower, run, Core.eval, atomEval, lookup]
    rw [ihC σ env ρ h]
    rw [ihA (shift σ) env _ (shift_good h _), ihB (shift σ) env _ (shift_good h _)]
  | bnot a ih =>
    intro σ env ρ h
    simp only [lower, run, primEval, atomEval, lookup, Core.eval]
    rw [ih σ env ρ h]
  | add a b ihA ihB =>
    intro σ env ρ h
    simp only [lower, run, primEval, atomEval, lookup, Core.eval]
    rw [ihA σ env ρ h, ihB (shift σ) env _ (shift_good h _)]
  | sub a b ihA ihB =>
    intro σ env ρ h
    simp only [lower, run, primEval, atomEval, lookup, Core.eval]
    rw [ihA σ env ρ h, ihB (shift σ) env _ (shift_good h _)]
  | eqWord a b ihA ihB =>
    intro σ env ρ h
    simp only [lower, run, primEval, atomEval, lookup, Core.eval]
    rw [ihA σ env ρ h, ihB (shift σ) env _ (shift_good h _)]
  | ult a b ihA ihB =>
    intro σ env ρ h
    simp only [lower, run, primEval, atomEval, lookup, Core.eval]
    rw [ihA σ env ρ h, ihB (shift σ) env _ (shift_good h _)]

def identityRen : Ren Γ Γ := fun v => v
def compile (e : Term Γ t) : Block Γ t := lower e identityRen

theorem compile_correct (e : Term Γ t) (env : Env Γ) :
    run (compile e) env = Core.eval e env :=
  lower_correct e identityRen env env (by intro t v; rfl)

theorem compile_all_runs (e : Term Γ t) (env : Env Γ) (v : Val t) :
    Runs env (compile e) v ↔ Core.eval e env = v := by
  rw [runs_iff, compile_correct]

theorem compile_defined (e : Term Γ t) (env : Env Γ) :
    Runs env (compile e) (Core.eval e env) :=
  (compile_all_runs e env _).mpr rfl

-- Count syntactic nodes including each atom occurrence (a variable reference
-- counts as one, not its unary de Bruijn index representation). This is
-- neither a byte-size theorem nor a bound on physical elaboration resources.
def sourceNodes : Term Γ t → Nat
  | .var _ | .boolean _ | .word _ | .unit => 1
  | .bind a b => 1 + sourceNodes a + sourceNodes b
  | .branch c a b => 1 + sourceNodes c + sourceNodes a + sourceNodes b
  | .bnot a => 1 + sourceNodes a
  | .add a b | .sub a b | .eqWord a b | .ult a b =>
    1 + sourceNodes a + sourceNodes b

def sourceDepth : Term Γ t → Nat
  | .var _ | .boolean _ | .word _ | .unit => 1
  | .bind a b => 1 + max (sourceDepth a) (sourceDepth b)
  | .branch c a b => 1 + max (sourceDepth c) (max (sourceDepth a) (sourceDepth b))
  | .bnot a => 1 + sourceDepth a
  | .add a b | .sub a b | .eqWord a b | .ult a b =>
    1 + max (sourceDepth a) (sourceDepth b)

def nodes : Block Γ t → Nat
  | .ret _ => 2
  | .op (.bnot _) => 2
  | .op _ => 3
  | .bind a b => 1 + nodes a + nodes b
  | .branch _ a b => 2 + nodes a + nodes b

-- Conservative slot budget: one fresh result per bind plus final result.
def binds : Block Γ t → Nat
  | .ret _ | .op _ => 0
  | .bind a b => 1 + binds a + binds b
  | .branch _ a b => binds a + binds b

theorem lower_nodes (e : Term Γ t) (σ : Ren Γ Δ) :
    nodes (lower e σ) ≤ 5 * sourceNodes e := by
  revert σ
  induction e generalizing Δ with
  | var v => intro σ; simp [lower, nodes, sourceNodes]
  | boolean b => intro σ; simp [lower, nodes, sourceNodes]
  | word w => intro σ; simp [lower, nodes, sourceNodes]
  | unit => intro σ; simp [lower, nodes, sourceNodes]
  | bind a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (liftRen σ)
    simp only [lower, nodes, sourceNodes]
    omega
  | branch c a b ihC ihA ihB =>
    intro σ
    have hC := ihC σ
    have hA := ihA (shift (a := .bool) σ)
    have hB := ihB (shift (a := .bool) σ)
    simp only [lower, nodes, sourceNodes]
    omega
  | bnot a ihA =>
    intro σ
    have hA := ihA σ
    simp only [lower, nodes, sourceNodes]
    omega
  | add a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, nodes, sourceNodes]
    omega
  | sub a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, nodes, sourceNodes]
    omega
  | eqWord a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, nodes, sourceNodes]
    omega
  | ult a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, nodes, sourceNodes]
    omega

theorem lower_binds (e : Term Γ t) (σ : Ren Γ Δ) :
    binds (lower e σ) ≤ 2 * sourceNodes e := by
  revert σ
  induction e generalizing Δ with
  | var v => intro σ; simp [lower, binds, sourceNodes]
  | boolean b => intro σ; simp [lower, binds, sourceNodes]
  | word w => intro σ; simp [lower, binds, sourceNodes]
  | unit => intro σ; simp [lower, binds, sourceNodes]
  | bind a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (liftRen σ)
    simp only [lower, binds, sourceNodes]
    omega
  | branch c a b ihC ihA ihB =>
    intro σ
    have hC := ihC σ
    have hA := ihA (shift (a := .bool) σ)
    have hB := ihB (shift (a := .bool) σ)
    simp only [lower, binds, sourceNodes]
    omega
  | bnot a ihA =>
    intro σ
    have hA := ihA σ
    simp only [lower, binds, sourceNodes]
    omega
  | add a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, binds, sourceNodes]
    omega
  | sub a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, binds, sourceNodes]
    omega
  | eqWord a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, binds, sourceNodes]
    omega
  | ult a b ihA ihB =>
    intro σ
    have hA := ihA σ
    have hB := ihB (shift (a := .word) σ)
    simp only [lower, binds, sourceNodes]
    omega

theorem compile_nodes (e : Term Γ t) : nodes (compile e) ≤ 5 * sourceNodes e :=
  lower_nodes e identityRen

theorem compile_binds (e : Term Γ t) : binds (compile e) ≤ 2 * sourceNodes e :=
  lower_binds e identityRen

-- Initial conservative pre-expansion gate for direct/admitted Core. It is
-- deliberately separate from legacy preflight. It refuses before compile;
-- admission's previous 512 visit / 128 depth limits remain unchanged.
def preflight (e : Term Γ t) : Bool :=
  Γ.length <= 16 && sourceDepth e <= 128 &&
  5 * sourceNodes e <= 4096 && 2 * sourceNodes e + 1 <= 1024

theorem preflight_bounds (e : Term Γ t) (h : preflight e = true) :
    nodes (compile e) ≤ 4096 ∧ binds (compile e) + 1 ≤ 1024 := by
  simp only [preflight, Bool.and_eq_true, decide_eq_true_eq] at h
  have hb : 5 * sourceNodes e ≤ 4096 ∧ 2 * sourceNodes e + 1 ≤ 1024 := ⟨h.1.2, h.2⟩
  have hn := compile_nodes e
  have hs := compile_binds e
  omega

end ProofScript.Shared
