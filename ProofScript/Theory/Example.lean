import ProofScript.Theory.Translation

/-! An actual structural translation between two toy languages.
This is not a model of Wasm, C or JavaScript. -/
namespace ProofScript.Theory.Example

abbrev Word := BitVec 32

inductive Expr where
  | input
  | lit (n : Word)
  | add (a b : Expr)
  deriving DecidableEq

def eval (x : Word) : Expr → Word
  | .input => x
  | .lit n => n
  | .add a b => eval x a + eval x b

inductive Instr where
  | input
  | push (n : Word)
  | add
  deriving DecidableEq

def run (x : Word) : List Instr → List Word → Option (List Word)
  | [], st => some st
  | .input :: k, st => run x k (x :: st)
  | .push n :: k, st => run x k (n :: st)
  | .add :: k, b :: a :: st => run x k ((a + b) :: st)
  | .add :: _, _ => none

def compile : Expr → List Instr → List Instr
  | .input, k => .input :: k
  | .lit n, k => .push n :: k
  | .add a b, k => compile a (compile b (.add :: k))

/-- A stronger continuation lemma gives correctness by structural induction. -/
theorem run_compile (e : Expr) (x : Word) (k : List Instr) (st : List Word) :
    run x (compile e k) st = run x k (eval x e :: st) := by
  induction e generalizing k st with
  | input => rfl
  | lit n => rfl
  | add a b ihA ihB =>
    simp only [compile, eval, ihA, ihB, run]

theorem compile_correct (e : Expr) (x : Word) :
    run x (compile e []) [] = some [eval x e] := by
  simpa only [run] using run_compile e x [] []

/-- Exact canonical *instruction list* checker, not an actual source-byte parser. -/
def check (e : Expr) (code : List Instr) : Bool :=
  decide (code = compile e [])

theorem check_sound (e : Expr) (code : List Instr)
    (h : check e code = true) :
    ∀ x, run x code [] = some [eval x e] := by
  have he : code = compile e [] := of_decide_eq_true h
  subst code
  exact compile_correct e

/-- The concrete source and target are connected to the abstract realization contract. -/
theorem compiled_realizes (e : Expr) :
    Realizes (fun x => eval x e)
      (fun x (o : Option (List Word)) => run x (compile e []) [] = o)
      (fun y o => o = some [y]) (fun _ => True) := by
  intro x _
  refine ⟨⟨some [eval x e], compile_correct e x⟩, ?_⟩
  intro o ho
  exact ho.symm.trans (compile_correct e x)

/-- Concrete mutation is rejected; verification uses kernel reduction, not native_decide. -/
example : check (.lit 0) [.push 1] = false := by decide
example : check (.add .input (.lit 1)) (compile (.add .input (.lit 1)) []) = true := by decide

#print axioms run_compile
#print axioms compile_correct
#print axioms check_sound
#print axioms compiled_realizes


/-! T3: generic normalized observation and witness contracts.
Total observers do not filter out outcomes. Their adequacy is a separate
semantic obligation; equivalence is relative to the declared observer. -/
universe u v w i j k h

def Normalize {A : Type u} {H : Type h} (obs : A → H) (b : Beh A) : Beh H :=
  Image (fun a x => obs a = x) b

def Singleton {A : Type u} (x : A) : Beh A := fun y => y = x

theorem normalize_nonempty {A : Type u} {H : Type h} {obs : A → H}
    {b : Beh A} (hb : HasBehavior b) : HasBehavior (Normalize obs b) := by
  obtain ⟨a, ha⟩ := hb
  exact ⟨obs a, a, ha, rfl⟩

theorem normalize_singleton {A : Type u} {H : Type h}
    (obs : A → H) (a : A) :
    ObsEq (Normalize obs (Singleton a)) (Singleton (obs a)) := by
  intro x
  constructor
  · rintro ⟨b, hb, he⟩
    change b = a at hb
    cases hb
    exact he.symm
  · intro hx
    exact ⟨a, rfl, hx.symm⟩

/-- A nonempty refinement of a singleton is exactly that singleton. -/
theorem singleton_refinement_eq {A : Type u} {x : A} {b : Beh A}
    (hr : Refines Eq (Singleton x) b) (hn : HasBehavior b) :
    ObsEq b (Singleton x) := by
  intro y
  constructor
  · intro hy
    obtain ⟨z, hz, he⟩ := hr y hy
    exact he.symm.trans hz
  · intro hy
    obtain ⟨z, hz⟩ := hn
    obtain ⟨a, ha, he⟩ := hr z hz
    have hzx : z = x := he.symm.trans ha
    have hyz : y = z := hy.trans hzx.symm
    cases hyz
    exact hz

theorem singleton_common_witness {A : Type u} {x : A} {s t : Beh A}
    (hs : Refines Eq (Singleton x) s) (ht : Refines Eq (Singleton x) t)
    (hns : HasBehavior s) (hnt : HasBehavior t) : ObsEq s t :=
  obsEq_trans (singleton_refinement_eq hs hns)
    (obsEq_symm (singleton_refinement_eq ht hnt))

/-- Common logical domain, two-way coverage, inhabited precondition, and
pointwise normalized equivalence for every admitted linked configuration. -/
def WitnessBridge {D : Type i} {I : Type j} {A : Type u} {H : Type h}
    (pre : D → Prop) (valid : I → Prop) (enc : D → I → Prop)
    (sem : I → Beh A) (obs : A → H) (witness : D → Beh H) : Prop :=
  HasBehavior pre ∧ ConfigCoverage pre valid enc ∧
  (∀ d x, pre d → valid x → enc d x →
    HasBehavior (witness d) ∧ ObsEq (Normalize obs (sem x)) (witness d))

/-- No pair-specific observer changes and no unrelated witness input. -/
theorem normalized_witness_equivalence
    {D : Type i} {I : Type j} {J : Type k} {A : Type u}
    {B : Type v} {H : Type h}
    {pre : D → Prop} {validS : I → Prop} {validT : J → Prop}
    {encS : D → I → Prop} {encT : D → J → Prop}
    {s : I → Beh A} {t : J → Beh B}
    {obsS : A → H} {obsT : B → H} {w₁ w₂ : D → Beh H}
    (hs : WitnessBridge pre validS encS s obsS w₁)
    (ht : WitnessBridge pre validT encT t obsT w₂)
    (hw : ∀ d, pre d → ObsEq (w₁ d) (w₂ d)) :
    ∀ d x y, pre d → validS x → validT y → encS d x → encT d y →
      ObsEq (Normalize obsS (s x)) (Normalize obsT (t y)) := by
  intro d x y hd hx hy hex hey
  exact witness_equivalence (hs.2.2 d x hd hx hex).2
    (ht.2.2 d y hd hy hey).2 (hw d hd)

/-- Every advertised logical input has a pair of covered concrete inputs.
This excludes a vacuous comparison over unlinked representations. -/
theorem witness_input_pairs
    {D : Type i} {I : Type j} {J : Type k}
    {pre : D → Prop} {validS : I → Prop} {validT : J → Prop}
    {encS : D → I → Prop} {encT : D → J → Prop}
    (hs : ConfigCoverage pre validS encS) (ht : ConfigCoverage pre validT encT) :
    ∀ d, pre d → ∃ x y, validS x ∧ validT y ∧ encS d x ∧ encT d y := by
  intro d hd
  obtain ⟨x, hx, hdx⟩ := hs.1 d hd
  obtain ⟨y, hy, hdy⟩ := ht.1 d hd
  exact ⟨x, y, hx, hy, hdx, hdy⟩

/-- Derive a witness bridge from T2 total realization and a justified decoder.
The common observer retains every non-return outcome and decoding failure. -/
def decodedObservation {Y : Type u} {Z : Type v}
    (decode : Z → Option Y) : Outcome Z → Outcome Y
  | .returned z => match decode z with
    | some y => .returned y
    | none => .error
  | .error => .error
  | .stuck => .stuck
  | .undefined => .undefined
  | .diverged => .diverged
  | .exhausted => .exhausted

theorem realized_witness_bridge
    {D : Type i} {I : Type j} {Y : Type u} {Z : Type v}
    {pre : D → Prop} {valid : I → Prop} {enc : D → I → Prop}
    {f : D → Y} {t : I → Beh (Outcome Z)} {r : Y → Z → Prop}
    {decode : Z → Option Y}
    (hn : HasBehavior pre) (hr : TotalRealizes f pre valid enc t r)
    (hd : DecodesRelation r decode) :
    WitnessBridge pre valid enc t (decodedObservation decode)
      (fun d => Singleton (Outcome.returned (f d))) := by
  refine ⟨hn, hr.1, ?_⟩
  intro d x hp hv he
  obtain ⟨hne, hall⟩ := hr.2 d x hp he hv
  refine ⟨⟨.returned (f d), rfl⟩, singleton_refinement_eq ?_ (normalize_nonempty hne)⟩
  intro o ho
  obtain ⟨raw, hraw, hobs⟩ := ho
  obtain ⟨z, hz, hrel⟩ := hall raw hraw
  refine ⟨.returned (f d), rfl, ?_⟩
  have hdecode := hd (f d) z hrel
  rw [hz, decodedObservation, hdecode] at hobs
  exact hobs

/-! Concrete stack safety: a structural height judgment independent of values. -/

inductive StackSafe : List Instr → Nat → Nat → Prop where
  | nil (n : Nat) : StackSafe [] n n
  | input {k : List Instr} {n m : Nat} :
      StackSafe k (n + 1) m → StackSafe (.input :: k) n m
  | push {k : List Instr} {n m : Nat} (v : Word) :
      StackSafe k (n + 1) m → StackSafe (.push v :: k) n m
  | add {k : List Instr} {n m : Nat} :
      StackSafe k (n + 1) m → StackSafe (.add :: k) (n + 2) m

theorem compile_stack_safe (e : Expr) (k : List Instr) (n m : Nat)
    (hk : StackSafe k (n + 1) m) : StackSafe (compile e k) n m := by
  induction e generalizing k n m with
  | input => exact StackSafe.input hk
  | lit v => exact StackSafe.push v hk
  | add a b ihA ihB =>
    apply ihA
    apply ihB
    exact StackSafe.add hk

theorem stack_safe_run {code : List Instr} {n m : Nat}
    (h : StackSafe code n m) (x : Word) (st : List Word)
    (hlen : st.length = n) :
    ∃ out, run x code st = some out ∧ out.length = m := by
  induction h generalizing st with
  | nil n =>
    exact ⟨st, rfl, hlen⟩
  | input hs ih =>
    exact ih (x :: st) (by simp [hlen])
  | push v hs ih =>
    exact ih (v :: st) (by simp [hlen])
  | add hs ih =>
    cases st with
    | nil => simp at hlen
    | cons b tail =>
      cases tail with
      | nil => simp at hlen
      | cons a rest =>
        apply ih ((a + b) :: rest)
        simp only [List.length_cons] at hlen ⊢
        omega

theorem compiled_stack_effect (e : Expr) (n : Nat) :
    StackSafe (compile e []) n (n + 1) :=
  compile_stack_safe e [] n (n + 1) (StackSafe.nil (n + 1))

theorem compiled_preserves_stack (e : Expr) (x : Word) (st : List Word) :
    run x (compile e []) st = some (eval x e :: st) := by
  simpa only [run] using run_compile e x [] st

theorem canonical_check_accepts (e : Expr) : check e (compile e []) = true :=
  decide_eq_true rfl

theorem check_stack_safe (e : Expr) (code : List Instr)
    (h : check e code = true) (n : Nat) : StackSafe code n (n + 1) := by
  have he : code = compile e [] := of_decide_eq_true h
  subst code
  exact compiled_stack_effect e n

/-! Target configuration uses a tagged stack input, with a real representation
difference (Word vs Word × Unit) and a full observation including bad shapes.
The tag has only one inhabitant; this is a deliberately minimal encoding. -/

def StackConfig := Word × Unit

def StackInputRep (x : Word) (cfg : StackConfig) : Prop := cfg.1 = x

def StackObserve : Option (List Word) → Outcome Word
  | some [v] => .returned v
  | none => .stuck
  | some _ => .error

def ExprSem (e : Expr) (x : Word) : Beh Word := Singleton (eval x e)

def StackSem (code : List Instr) (cfg : StackConfig) : Beh (Option (List Word)) :=
  Singleton (run cfg.1 code [])

def MathWitness (e : Expr) (x : Word) : Beh (Outcome Word) :=
  Singleton (.returned (eval x e))

theorem stack_input_coverage :
    ConfigCoverage (fun (_ : Word) => True) (fun (_ : StackConfig) => True)
      StackInputRep := by
  constructor
  · intro x _
    exact ⟨(x, ()), True.intro, rfl⟩
  · intro cfg _
    exact ⟨cfg.1, True.intro, rfl⟩

theorem source_witness (e : Expr) :
    WitnessBridge (fun (_ : Word) => True) (fun (_ : Word) => True) Eq
      (ExprSem e) Outcome.returned (MathWitness e) := by
  refine ⟨⟨0, True.intro⟩, ⟨?_, ?_⟩, ?_⟩
  · intro x _
    exact ⟨x, True.intro, rfl⟩
  · intro x _
    exact ⟨x, True.intro, rfl⟩
  · intro d x _ _ h
    cases h
    exact ⟨⟨.returned (eval d e), rfl⟩, normalize_singleton Outcome.returned (eval d e)⟩

theorem stack_witness_of_correct (e : Expr) (code : List Instr)
    (hc : ∀ x, run x code [] = some [eval x e]) :
    WitnessBridge (fun (_ : Word) => True) (fun (_ : StackConfig) => True)
      StackInputRep (StackSem code) StackObserve (MathWitness e) := by
  refine ⟨⟨0, True.intro⟩, stack_input_coverage, ?_⟩
  intro d cfg _ _ he
  have hrun : run cfg.1 code [] = some [eval d e] := by
    change cfg.1 = d at he
    rw [he]
    exact hc d
  refine ⟨⟨.returned (eval d e), rfl⟩, ?_⟩
  change ObsEq (Normalize StackObserve (Singleton (run cfg.1 code [])))
    (Singleton (.returned (eval d e)))
  rw [hrun]
  exact normalize_singleton StackObserve (some [eval d e])

theorem compiled_witness (e : Expr) :
    WitnessBridge (fun (_ : Word) => True) (fun (_ : StackConfig) => True)
      StackInputRep (StackSem (compile e [])) StackObserve (MathWitness e) :=
  stack_witness_of_correct e _ (compile_correct e)

theorem checked_witness (e : Expr) (code : List Instr)
    (h : check e code = true) :
    WitnessBridge (fun (_ : Word) => True) (fun (_ : StackConfig) => True)
      StackInputRep (StackSem code) StackObserve (MathWitness e) :=
  stack_witness_of_correct e code (check_sound e code h)

theorem compiled_observational_equivalence (e : Expr) (x : Word) (cfg : StackConfig)
    (he : StackInputRep x cfg) :
    ObsEq (Normalize Outcome.returned (ExprSem e x))
      (Normalize StackObserve (StackSem (compile e []) cfg)) :=
  normalized_witness_equivalence (source_witness e) (compiled_witness e)
    (fun d _ => obsEq_refl (MathWitness e d)) x x cfg True.intro True.intro True.intro rfl he

/-- A distinct noncanonical implementation with a redundant zero addition. -/
def alternative (e : Expr) : List Instr := compile e [.push 0, .add]

theorem alternative_correct (e : Expr) (x : Word) :
    run x (alternative e) [] = some [eval x e] := by
  rw [alternative, run_compile]
  simp [run]

theorem alternative_witness (e : Expr) :
    WitnessBridge (fun (_ : Word) => True) (fun (_ : StackConfig) => True)
      StackInputRep (StackSem (alternative e)) StackObserve (MathWitness e) :=
  stack_witness_of_correct e _ (alternative_correct e)

theorem implementations_equivalent (e : Expr) (x : Word) (cfg₁ cfg₂ : StackConfig)
    (h₁ : StackInputRep x cfg₁) (h₂ : StackInputRep x cfg₂) :
    ObsEq (Normalize StackObserve (StackSem (compile e []) cfg₁))
      (Normalize StackObserve (StackSem (alternative e) cfg₂)) :=
  normalized_witness_equivalence (compiled_witness e) (alternative_witness e)
    (fun d _ => obsEq_refl (MathWitness e d)) x cfg₁ cfg₂
      True.intro True.intro True.intro h₁ h₂

theorem alternative_rejected : check .input (alternative .input) = false := by decide
theorem mutation_literal_rejected : check (.lit 0) [.push 1] = false := by decide
theorem mutation_operation_rejected :
    check (.add .input (.lit 1)) [.input, .push 1, .push 0] = false := by decide
theorem mutation_missing_add_rejected :
    check (.add .input (.lit 1)) [.input, .push 1] = false := by decide
theorem malformed_rejected : check .input [.add] = false := by decide
theorem malformed_underflow : run 0 [.add] [] = none := by decide
theorem malformed_not_safe : ¬ StackSafe [.add] 0 1 := by
  intro h
  cases h

theorem max_word_wrap :
    run (4294967295 : Word) (compile (.add .input (.lit 1)) []) [] = some [0] := by decide
theorem zero_word_boundary :
    run (0 : Word) (compile (.add .input (.lit 1)) []) [] = some [1] := by decide
theorem max_plus_max :
    run (4294967295 : Word) (compile (.add .input .input) []) [] =
      some [4294967294] := by decide

/-! N10 and N11: broad relations and unproved common witness translations. -/

theorem mutual_broad_refinement_not_equality :
    Refines (fun (_ : Bool) (_ : Bool) => True) (Singleton false) (Singleton true) ∧
    Refines (fun (_ : Bool) (_ : Bool) => True) (Singleton true) (Singleton false) ∧
    ¬ ObsEq (Singleton false) (Singleton true) := by
  refine ⟨?_, ?_, ?_⟩
  · intro b _
    exact ⟨false, rfl, True.intro⟩
  · intro b _
    exact ⟨true, rfl, True.intro⟩
  · intro h
    have bad : false = true := (h false).mp rfl
    cases bad

def brokenWitnessCompiler (_ : Expr) : List Instr := [.push 0]

theorem identical_code_not_source_equivalence :
    brokenWitnessCompiler (.lit 0) = brokenWitnessCompiler (.lit 1) ∧
    ¬ ObsEq (ExprSem (.lit 0) 0) (ExprSem (.lit 1) 0) := by
  constructor
  · rfl
  · intro h
    have bad : (0 : Word) = 1 := (h 0).mp rfl
    exact (by decide : (0 : Word) ≠ 1) bad

/-- Same toy instruction list, different instantiation/input environments. -/
theorem identical_code_different_inputs :
    ¬ ObsEq (Normalize StackObserve (StackSem [.input] (0, ())))
      (Normalize StackObserve (StackSem [.input] (1, ()))) := by
  intro h
  have h0 : Normalize StackObserve (StackSem [.input] (0, ())) (.returned 0) :=
    ⟨some [0], rfl, rfl⟩
  obtain ⟨o, ho, he⟩ := (h (.returned 0)).mp h0
  change o = some [1] at ho
  subst o
  have bad : Outcome.returned (1 : Word) = Outcome.returned 0 := he
  exact (by decide : Outcome.returned (1 : Word) ≠ Outcome.returned 0) bad

end ProofScript.Theory.Example
