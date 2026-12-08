import ProofScript.Theory.Example

/-! T4 portable scalar profile. This is an intrinsic deep embedding with a
total mathematical evaluator and an independently presented big-step judgment.
No production extraction, target syntax, runtime or module loader. -/
namespace ProofScript.Core

abbrev Word := BitVec 32

inductive Ty where
  | bool
  | word
  | unit
  deriving DecidableEq, Repr

abbrev Val : Ty → Type
  | .bool => Bool
  | .word => Word
  | .unit => Unit

inductive Var : List Ty → Ty → Type where
  | here : Var (t :: Γ) t
  | there : Var Γ t → Var (s :: Γ) t

inductive Env : List Ty → Type where
  | nil : Env []
  | cons : Val t → Env Γ → Env (t :: Γ)

def lookup : Var Γ t → Env Γ → Val t
  | .here, .cons v _ => v
  | .there i, .cons _ rest => lookup i rest

inductive Term : List Ty → Ty → Type where
  | var : Var Γ t → Term Γ t
  | boolean : Bool → Term Γ .bool
  | word : Word → Term Γ .word
  | unit : Term Γ .unit
  | bind : Term Γ a → Term (a :: Γ) b → Term Γ b
  | branch : Term Γ .bool → Term Γ t → Term Γ t → Term Γ t
  | bnot : Term Γ .bool → Term Γ .bool
  | add : Term Γ .word → Term Γ .word → Term Γ .word
  | sub : Term Γ .word → Term Γ .word → Term Γ .word
  | eqWord : Term Γ .word → Term Γ .word → Term Γ .bool
  | ult : Term Γ .word → Term Γ .word → Term Γ .bool

def wordEq (x y : Word) : Bool := decide (x = y)
def wordLt (x y : Word) : Bool := decide (x.toNat < y.toNat)

def eval : Term Γ t → Env Γ → Val t
  | .var v, env => lookup v env
  | .boolean b, _ => b
  | .word w, _ => w
  | .unit, _ => ()
  | .bind rhs body, env => eval body (.cons (eval rhs env) env)
  | .branch c yes no, env => if (eval c env : Bool) then eval yes env else eval no env
  | .bnot a, env => !(eval a env)
  | .add a b, env => (eval a env : Word) + (eval b env : Word)
  | .sub a b, env => (eval a env : Word) - (eval b env : Word)
  | .eqWord a b, env => wordEq (eval a env) (eval b env)
  | .ult a b, env => wordLt (eval a env) (eval b env)

/-- The rules distinguish the selected branch, and bind the result of the
right-hand side before evaluating the body. Values are indexed by type. -/
inductive Evaluates : {Γ : List Ty} → {t : Ty} → Env Γ → Term Γ t → Val t → Prop where
  | var (env : Env Γ) (v : Var Γ t) :
      Evaluates env (.var v) (lookup v env)
  | boolean (env : Env Γ) (b : Bool) : Evaluates env (.boolean b) b
  | word (env : Env Γ) (w : Word) : Evaluates env (.word w) w
  | unit (env : Env Γ) : Evaluates env .unit ()
  | bind {env : Env Γ} {rhs : Term Γ a} {body : Term (a :: Γ) b}
      {v : Val a} {out : Val b} :
      Evaluates env rhs v → Evaluates (.cons v env) body out →
      Evaluates env (.bind rhs body) out
  | yes {env : Env Γ} {c : Term Γ .bool} {l r : Term Γ t} {v : Val t} :
      Evaluates env c true → Evaluates env l v → Evaluates env (.branch c l r) v
  | no {env : Env Γ} {c : Term Γ .bool} {l r : Term Γ t} {v : Val t} :
      Evaluates env c false → Evaluates env r v → Evaluates env (.branch c l r) v
  | bnot {env : Env Γ} {a : Term Γ .bool} {v : Bool} :
      Evaluates env a v → Evaluates env (.bnot a) (!v)
  | add {env : Env Γ} {a b : Term Γ .word} {x y : Word} :
      Evaluates env a x → Evaluates env b y → Evaluates env (.add a b) (x + y)
  | sub {env : Env Γ} {a b : Term Γ .word} {x y : Word} :
      Evaluates env a x → Evaluates env b y → Evaluates env (.sub a b) (x - y)
  | eqWord {env : Env Γ} {a b : Term Γ .word} {x y : Word} :
      Evaluates env a x → Evaluates env b y → Evaluates env (.eqWord a b) (wordEq x y)
  | ult {env : Env Γ} {a b : Term Γ .word} {x y : Word} :
      Evaluates env a x → Evaluates env b y → Evaluates env (.ult a b) (wordLt x y)

theorem evaluates_sound {env : Env Γ} {e : Term Γ t} {v : Val t}
    (h : Evaluates env e v) : eval e env = v := by
  induction h <;> simp_all [eval, Val] <;> try rfl

theorem evaluates_complete (e : Term Γ t) (env : Env Γ) :
    Evaluates env e (eval e env) := by
  revert env
  induction e with
  | var v => intro env; exact Evaluates.var env v
  | boolean b => intro env; exact Evaluates.boolean env b
  | word w => intro env; exact Evaluates.word env w
  | unit => intro env; exact Evaluates.unit env
  | bind rhs body ihR ihB =>
    intro env
    exact Evaluates.bind (ihR env) (ihB (.cons (eval rhs env) env))
  | branch c l r ihC ihL ihR =>
    intro env
    cases hc : eval c env with
    | false =>
      have hcond : Evaluates env c false := hc ▸ ihC env
      simpa [eval, hc] using (Evaluates.no (l := l) hcond (ihR env))
    | true =>
      have hcond : Evaluates env c true := hc ▸ ihC env
      simpa [eval, hc] using (Evaluates.yes (r := r) hcond (ihL env))
  | bnot a ih => intro env; exact Evaluates.bnot (ih env)
  | add a b ihA ihB => intro env; exact Evaluates.add (ihA env) (ihB env)
  | sub a b ihA ihB => intro env; exact Evaluates.sub (ihA env) (ihB env)
  | eqWord a b ihA ihB => intro env; exact Evaluates.eqWord (ihA env) (ihB env)
  | ult a b ihA ihB => intro env; exact Evaluates.ult (ihA env) (ihB env)

theorem evaluates_iff (e : Term Γ t) (env : Env Γ) (v : Val t) :
    Evaluates env e v ↔ eval e env = v := by
  constructor
  · exact evaluates_sound
  · intro h
    rw [← h]
    exact evaluates_complete e env

theorem evaluates_deterministic {env : Env Γ} {e : Term Γ t} {x y : Val t}
    (hx : Evaluates env e x) (hy : Evaluates env e y) : x = y :=
  (evaluates_sound hx).symm.trans (evaluates_sound hy)

theorem evaluates_total (e : Term Γ t) (env : Env Γ) :
    ∃ v, Evaluates env e v := ⟨eval e env, evaluates_complete e env⟩

def behavior (e : Term Γ t) (env : Env Γ) : Theory.Beh (Theory.Outcome (Val t)) :=
  fun o => ∃ v, Evaluates env e v ∧ o = .returned v

theorem core_total_realizes (e : Term Γ t) :
    Theory.TotalRealizes (eval e) (fun _ => True) (fun _ => True) Eq
      (behavior e) Eq := by
  refine ⟨⟨?_, ?_⟩, ?_⟩
  · intro x _
    exact ⟨x, True.intro, rfl⟩
  · intro x _
    exact ⟨x, True.intro, rfl⟩
  · intro d x _ he _
    cases he
    refine ⟨⟨.returned (eval e d), eval e d, evaluates_complete e d, rfl⟩, ?_⟩
    intro o ho
    obtain ⟨v, hv, hret⟩ := ho
    exact ⟨v, hret, evaluates_sound hv⟩

theorem add_mod (x y : Word) :
    (x + y).toNat = (x.toNat + y.toNat) % (2 ^ 32) := BitVec.toNat_add x y

theorem sub_mod (x y : Word) :
    (x - y).toNat = (2 ^ 32 + x.toNat - y.toNat) % (2 ^ 32) := by
  rw [BitVec.toNat_sub]
  omega

theorem word_range (x : Word) : x.toNat < 2 ^ 32 := x.isLt

theorem wordEq_correct (x y : Word) : wordEq x y = true ↔ x = y := by
  simp [wordEq]

theorem wordLt_correct (x y : Word) :
    wordLt x y = true ↔ x.toNat < y.toNat := by
  simp [wordLt]

/-! Named ordinary Lean declarations, defined independently of the deep syntax.
Manual quotation in this stage; theorem statements refer to these exact constants. -/

def sourceInc (x : Word) : Word := x + 1

def sourceBelow (x limit : Word) : Bool := decide (x.toNat < limit.toNat)

def sourceUpdate (x limit : Word) : Word :=
  if sourceBelow x limit then
    let y := sourceInc x
    y + y
  else x - 1

def sourceAllowed (enabled : Bool) (x limit : Word) : Bool :=
  if enabled then sourceBelow x limit else false

def sourceProofInc (x : Word) (_h : x.toNat < 2 ^ 32) : Word :=
  sourceInc x

def incCore : Term [.word] .word :=
  .add (.var .here) (.word 1)

def belowCore : Term [.word, .word] .bool :=
  .ult (.var .here) (.var (.there .here))

/-- The two helper calls are manually inlined. The local binding shares the
result of sourceInc; no recursion or host call is represented in Core. -/
def updateCore : Term [.word, .word] .word :=
  .branch belowCore
    (.bind (.add (.var .here) (.word 1)) (.add (.var .here) (.var .here)))
    (.sub (.var .here) (.word 1))

def allowedCore : Term [.bool, .word, .word] .bool :=
  .branch (.var .here)
    (.ult (.var (.there .here)) (.var (.there (.there .here))))
    (.boolean false)

def env1 (x : Word) : Env [.word] := .cons x .nil
def env2 (x limit : Word) : Env [.word, .word] := .cons x (.cons limit .nil)
def env3 (enabled : Bool) (x limit : Word) : Env [.bool, .word, .word] :=
  .cons enabled (env2 x limit)

theorem inc_corresponds (x : Word) : eval incCore (env1 x) = sourceInc x := by
  simp [eval, lookup, incCore, env1, sourceInc]

theorem below_corresponds (x limit : Word) :
    eval belowCore (env2 x limit) = sourceBelow x limit := by
  simp [eval, lookup, belowCore, env2, sourceBelow, wordLt]

theorem update_corresponds (x limit : Word) :
    eval updateCore (env2 x limit) = sourceUpdate x limit := by
  simp [eval, lookup, updateCore, belowCore, env2, sourceUpdate, sourceBelow, sourceInc, wordLt]

theorem allowed_corresponds (enabled : Bool) (x limit : Word) :
    eval allowedCore (env3 enabled x limit) = sourceAllowed enabled x limit := by
  simp [eval, lookup, allowedCore, env3, env2, sourceAllowed, sourceBelow, wordLt]

/-- The exact proof argument is irrelevant to this particular computation.
No general dependent type erasure theorem is asserted. -/
theorem proof_inc_corresponds (x : Word) (h : x.toNat < 2 ^ 32) :
    eval incCore (env1 x) = sourceProofInc x h := by
  exact inc_corresponds x

theorem proof_inc_irrelevant (x : Word) (h₁ h₂ : x.toNat < 2 ^ 32) :
    sourceProofInc x h₁ = sourceProofInc x h₂ := rfl

theorem update_relational_correspondence (x limit : Word) (v : Word) :
    Evaluates (env2 x limit) updateCore v ↔ sourceUpdate x limit = v := by
  exact (evaluates_iff updateCore (env2 x limit) v).trans (by rw [update_corresponds])

/-- A reusable manual quotation certificate is indexed by the exact source
function and explicit representation of its input. -/
def Corresponds {D : Type} (source : D → Val t) (encode : D → Env Γ)
    (e : Term Γ t) : Prop := ∀ d, eval e (encode d) = source d

theorem inc_certificate : Corresponds sourceInc env1 incCore := inc_corresponds

theorem update_certificate :
    Corresponds (fun p : Word × Word => sourceUpdate p.1 p.2)
      (fun p => env2 p.1 p.2) updateCore := by
  intro p
  exact update_corresponds p.1 p.2

theorem correspondence_realizes {D : Type} {source : D → Val t}
    {encode : D → Env Γ} {e : Term Γ t}
    (h : Corresponds source encode e) :
    Theory.Realizes source (fun d => behavior e (encode d))
      (fun y o => o = Theory.Outcome.returned y) (fun _ => True) := by
  intro d _
  have hv : Evaluates (encode d) e (source d) := (evaluates_iff e (encode d) (source d)).mpr (h d)
  refine ⟨⟨.returned (source d), source d, hv, rfl⟩, ?_⟩
  intro o ho
  obtain ⟨v, he, hr⟩ := ho
  have hh : v = source d := (evaluates_sound he).symm.trans (h d)
  rw [hh] at hr
  exact hr

theorem source_update_realized :
    Theory.Realizes (fun p : Word × Word => sourceUpdate p.1 p.2)
      (fun p => behavior updateCore (env2 p.1 p.2))
      (fun y o => o = Theory.Outcome.returned y) (fun _ => True) :=
  correspondence_realizes update_certificate

/-! Negative correspondence and type-admission fixtures. -/
def wrongIncCore : Term [.word] .word := .sub (.var .here) (.word 1)

theorem wrong_inc_not_corresponding :
    ¬ Corresponds sourceInc env1 wrongIncCore := by
  intro h
  have bad := h (0 : Word)
  exact (by decide : eval wrongIncCore (env1 0) ≠ sourceInc 0) bad

theorem increment_boundary :
    eval incCore (env1 4294967295) = 0 := by decide

theorem update_true_branch :
    eval updateCore (env2 1 10) = 4 := by decide

theorem update_false_branch :
    eval updateCore (env2 10 1) = 9 := by decide

theorem subtraction_wrap :
    eval (.sub (.word 0) (.word 1) : Term [] .word) .nil = 4294967295 := by decide

theorem unsigned_comparison_boundary :
    eval (.ult (.word 4294967295) (.word 0) : Term [] .bool) .nil = false := by decide

theorem boolean_not_example :
    eval (.bnot (.boolean true) : Term [] .bool) .nil = false := by decide

theorem equality_example :
    eval (.eqWord (.word 7) (.word 7) : Term [] .bool) .nil = true := by decide

theorem unit_example : eval (.unit : Term [] .unit) .nil = () := rfl

#check_failure (Term.var Var.here : Term [] .word)
#check_failure (Term.var Var.here : Term [.bool] .word)
#check_failure (Term.add (Term.boolean true) (Term.word 1) : Term [] .word)
#check_failure (Term.branch (Term.word 1) (Term.word 2) (Term.word 3) : Term [] .word)
#check_failure (Term.branch (Term.boolean true) (Term.word 2) (Term.boolean false) : Term [] .word)
#check_failure (Term.word (1.5 : Float) : Term [] .word)
#check_failure (Term.word (IO.println "effect") : Term [] .word)
#check_failure (Term.div : Term [] .word)
#check_failure (Term.call : Term [] .word)

/-! Audit the actual named source declarations' direct constants and local
dependency closure. The imported logical primitive library is the pinned
Lean trust boundary, not an automatically admitted executable runtime. -/
open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let roots : List Name := [``sourceInc, ``sourceBelow, ``sourceUpdate,
    ``sourceAllowed, ``sourceProofInc, ``Word]
  for n in roots do
    match env.find? n with
    | some (.defnInfo info) =>
      let refs := info.type.getUsedConstants ++ info.value.getUsedConstants
      logInfo m!"CORE_SOURCE_DEPS {n}: {refs}"
      for dep in refs do
        if (`ProofScript).isPrefixOf dep && !roots.contains dep then
          throwError "Unexpected local source dependency: {n} -> {dep}"
    | _ => throwError "Expected ordinary definition: {n}"

end ProofScript.Core
