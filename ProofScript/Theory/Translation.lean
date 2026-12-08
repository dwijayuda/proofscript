import ProofScript.Theory.Foundation

namespace ProofScript.Theory

universe u v w i a b c

def Semantics (P : Type u) (I : Type i) (O : Type a) :=
  P → I → Beh O

def PassCorrect {P : Type u} {Q : Type v} {I : Type i}
    {A : Type a} {B : Type b}
    (source : Semantics P I A) (target : Semantics Q I B)
    (admitted : P → I → Prop) (r : A → B → Prop)
    (f : P → Option Q) : Prop :=
  ∀ p q, f p = some q → ∀ x, admitted p x →
    Refines r (source p x) (target q x)

def composePass {P : Type u} {Q : Type v} {R : Type w}
    (f : P → Option Q) (g : Q → Option R) (p : P) : Option R :=
  match f p with
  | none => none
  | some q => g q

theorem pass_correct_comp {P : Type u} {Q : Type v} {R : Type w}
    {I : Type i} {A : Type a} {B : Type b} {C : Type c}
    {s : Semantics P I A} {t : Semantics Q I B} {z : Semantics R I C}
    {admitS : P → I → Prop} {admitT : Q → I → Prop}
    {r : A → B → Prop} {q : B → C → Prop}
    {f : P → Option Q} {g : Q → Option R}
    (hf : PassCorrect s t admitS r f)
    (hg : PassCorrect t z admitT q g)
    (admission : ∀ p m, f p = some m → ∀ x, admitS p x → admitT m x) :
    PassCorrect s z admitS (RelComp r q) (composePass f g) := by
  intro p n hn x hx
  cases hm : f p with
  | none => simp [composePass, hm] at hn
  | some m =>
    have hmn : g m = some n := by simpa [composePass, hm] using hn
    exact refines_comp (hf p m hm x hx)
      (hg m n hmn x (admission p m hm x hx))

/-- A checker is sound only relative to the precise proposition Good. -/
def ValidatorSound {P : Type u} {Q : Type v} {Cert : Type w}
    (check : P → Q → Cert → Bool) (good : P → Q → Prop) : Prop :=
  ∀ p q c, check p q c = true → good p q

def validated {P : Type u} {Q : Type v} {Cert : Type w}
    (check : P → Q → Cert → Bool) (p : P) (q : Q) (c : Cert) : Option Q :=
  if check p q c then some q else none

theorem validated_sound {P : Type u} {Q : Type v} {Cert : Type w}
    {check : P → Q → Cert → Bool} {good : P → Q → Prop}
    (h : ValidatorSound check good) {p : P} {q t : Q} {c : Cert}
    (ha : validated check p q c = some t) : good p t := by
  cases hc : check p q c with
  | false => simp [validated, hc] at ha
  | true =>
    have he : q = t := by simpa [validated, hc] using ha
    cases he
    exact h p q c hc

def FunctionRelated {X : Type u} {X' : Type v} {Y : Type w} {Y' : Type i}
    (ri : X → X' → Prop) (ro : Y → Y' → Prop)
    (f : X → Y) (g : X' → Y') : Prop :=
  ∀ x x', ri x x' → ro (f x) (g x')

theorem function_related_comp
    {X : Type u} {Y : Type v} {Z : Type w}
    {X' : Type i} {Y' : Type a} {Z' : Type b}
    {rx : X → X' → Prop} {ry : Y → Y' → Prop} {rz : Z → Z' → Prop}
    {f : X → Y} {f' : X' → Y'} {g : Y → Z} {g' : Y' → Z'}
    (hf : FunctionRelated rx ry f f') (hg : FunctionRelated ry rz g g') :
    FunctionRelated rx rz (g ∘ f) (g' ∘ f') := by
  intro x x' h
  exact hg (f x) (f' x') (hf x x' h)

/-- For a total function, require a nonempty target and every outcome to agree.
The caller must choose an observation type including divergence/error when relevant. -/
def Realizes {X : Type u} {Y : Type v} {O : Type w}
    (f : X → Y) (target : X → Beh O) (r : Y → O → Prop)
    (pre : X → Prop) : Prop :=
  ∀ x, pre x → HasBehavior (target x) ∧ ∀ o, target x o → r (f x) o

theorem realizes_property {X : Type u} {Y : Type v} {O : Type w}
    {f : X → Y} {target : X → Beh O} {r : Y → O → Prop}
    {pre : X → Prop} {spec : X → Y → Prop} {post : X → O → Prop}
    (h : Realizes f target r pre) (hs : ∀ x, pre x → spec x (f x))
    (bridge : ∀ x y o, r y o → spec x y → post x o) :
    ∀ x, pre x → HasBehavior (target x) ∧ Satisfies (target x) (post x) := by
  intro x hx
  obtain ⟨hn, hall⟩ := h x hx
  refine ⟨hn, ?_⟩
  intro o ho
  exact bridge x (f x) o (hall o ho) (hs x hx)

#print axioms pass_correct_comp
#print axioms validated_sound
#print axioms function_related_comp
#print axioms realizes_property


/-! T2: heterogeneous configurations and dependent observation bridges. -/

universe j k

/-- Sound on success; transfer of admission is part of the contract. -/
def HeteroPassCorrect {P : Type u} {Q : Type v}
    {I : Type i} {J : Type j} {A : Type a} {B : Type b}
    (s : Semantics P I A) (t : Semantics Q J B)
    (asrc : P → I → Prop) (atgt : Q → J → Prop)
    (link : I → J → Prop) (rel : I → J → A → B → Prop)
    (f : P → Option Q) : Prop :=
  ∀ p q, f p = some q → ∀ x y, asrc p x → link x y →
    atgt q y ∧ Refines (rel x y) (s p x) (t q y)

/-- Public endpoint configurations must factor through the same intermediate input. -/
def InputFactors {I : Type i} {J : Type j} {K : Type k}
    (l : I → J → Prop) (m : J → K → Prop)
    (n : I → K → Prop) : Prop :=
  ∀ x z, n x z → ∃ y, l x y ∧ m y z

/-- The observation relation retains the same intermediate configuration in both bridges. -/
def ConfigRelComp {I : Type i} {J : Type j} {K : Type k}
    {A : Type a} {B : Type b} {C : Type c}
    (l : I → J → Prop) (m : J → K → Prop)
    (r : I → J → A → B → Prop) (q : J → K → B → C → Prop) :
    I → K → A → C → Prop :=
  fun x z a c => ∃ y, l x y ∧ m y z ∧ RelComp (r x y) (q y z) a c

theorem hetero_pass_id {P : Type u} {I : Type i} {A : Type a}
    (s : Semantics P I A) (admitted : P → I → Prop) :
    HeteroPassCorrect s s admitted admitted Eq (fun _ _ => Eq) some := by
  intro p q h x y hx hxy
  cases h
  cases hxy
  exact ⟨hx, refines_refl (s p x)⟩

theorem hetero_pass_comp {P : Type u} {Q : Type v} {R : Type w}
    {I : Type i} {J : Type j} {K : Type k}
    {A : Type a} {B : Type b} {C : Type c}
    {s : Semantics P I A} {t : Semantics Q J B} {z : Semantics R K C}
    {asrc : P → I → Prop} {amid : Q → J → Prop} {atgt : R → K → Prop}
    {l : I → J → Prop} {m : J → K → Prop} {n : I → K → Prop}
    {r : I → J → A → B → Prop} {q : J → K → B → C → Prop}
    {f : P → Option Q} {g : Q → Option R}
    (hf : HeteroPassCorrect s t asrc amid l r f)
    (hg : HeteroPassCorrect t z amid atgt m q g)
    (factor : InputFactors l m n) :
    HeteroPassCorrect s z asrc atgt n (ConfigRelComp l m r q) (composePass f g) := by
  intro p out hout x zz hx hlink
  cases hm : f p with
  | none => simp [composePass, hm] at hout
  | some mid =>
    have hgo : g mid = some out := by simpa [composePass, hm] using hout
    obtain ⟨y, hl, hr⟩ := factor x zz hlink
    obtain ⟨hy, hst⟩ := hf p mid hm x y hx hl
    obtain ⟨hz, htz⟩ := hg mid out hgo y zz hy hr
    refine ⟨hz, ?_⟩
    intro co hco
    obtain ⟨bo, hbo, hbc⟩ := htz co hco
    obtain ⟨ao, hao, hab⟩ := hst bo hbo
    exact ⟨ao, hao, ⟨y, hl, hr, ⟨bo, hab, hbc⟩⟩⟩

theorem hetero_pass_property {P : Type u} {Q : Type v}
    {I : Type i} {J : Type j} {A : Type a} {B : Type b}
    {s : Semantics P I A} {t : Semantics Q J B}
    {asrc : P → I → Prop} {atgt : Q → J → Prop}
    {link : I → J → Prop} {rel : I → J → A → B → Prop}
    {f : P → Option Q} {p : P} {q : Q} {x : I} {y : J}
    {ps : A → Prop} {pt : B → Prop}
    (h : HeteroPassCorrect s t asrc atgt link rel f)
    (hs : f p = some q) (ha : asrc p x) (hl : link x y)
    (hp : Satisfies (s p x) ps)
    (bridge : ∀ a b, rel x y a b → ps a → pt b) :
    atgt q y ∧ Satisfies (t q y) pt := by
  obtain ⟨hy, hr⟩ := h p q hs x y ha hl
  exact ⟨hy, refines_property hr hp bridge⟩

/-- Both directions of advertised configuration coverage; independent of soundness. -/
def ConfigCoverage {I : Type i} {J : Type j}
    (asrc : I → Prop) (atgt : J → Prop) (link : I → J → Prop) : Prop :=
  (∀ x, asrc x → ∃ y, atgt y ∧ link x y) ∧
  (∀ y, atgt y → ∃ x, asrc x ∧ link x y)

theorem coverage_comp {I : Type i} {J : Type j} {K : Type k}
    {asrc : I → Prop} {amid : J → Prop} {atgt : K → Prop}
    {l : I → J → Prop} {m : J → K → Prop}
    (h₁ : ConfigCoverage asrc amid l) (h₂ : ConfigCoverage amid atgt m) :
    ConfigCoverage asrc atgt (RelComp l m) := by
  constructor
  · intro x hx
    obtain ⟨y, hy, hl⟩ := h₁.1 x hx
    obtain ⟨z, hz, hm⟩ := h₂.1 y hy
    exact ⟨z, hz, ⟨y, hl, hm⟩⟩
  · intro z hz
    obtain ⟨y, hy, hm⟩ := h₂.2 z hz
    obtain ⟨x, hx, hl⟩ := h₁.2 y hy
    exact ⟨x, hx, ⟨y, hl, hm⟩⟩

theorem composite_input_factors {I : Type i} {J : Type j} {K : Type k}
    (l : I → J → Prop) (m : J → K → Prop) :
    InputFactors l m (RelComp l m) := by
  intro x z h
  exact h

/-! T2: explicit outcomes and execution adequacy. No transition-system completeness
claim is made merely by introducing these tags. -/

inductive Outcome (Y : Type u) where
  | returned (value : Y)
  | error
  | stuck
  | undefined
  | diverged
  | exhausted
  deriving DecidableEq

def Defined {Y : Type u} : Outcome Y → Prop
  | .stuck | .undefined => False
  | _ => True

def IsReturn {Y : Type u} (o : Outcome Y) : Prop :=
  ∃ y, o = .returned y

def ReturnRelated {Y : Type u} {Z : Type v}
    (r : Y → Z → Prop) (y : Y) (o : Outcome Z) : Prop :=
  ∃ z, o = .returned z ∧ r y z

def AllDefined {Y : Type u} (b : Beh (Outcome Y)) : Prop :=
  Satisfies b Defined

def MustReturn {Y : Type u} (b : Beh (Outcome Y)) : Prop :=
  Satisfies b IsReturn

/-- Every actual maximal run must be represented. The caller supplies the run model. -/
def ExecutionAdequate {Run : Type u} {Y : Type v}
    (runs : Beh Run) (observe : Run → Outcome Y)
    (reported : Beh (Outcome Y)) : Prop :=
  ∀ r, runs r → reported (observe r)

/-- Each reported outcome has an actual run: no invented outcomes. -/
def ExecutionSound {Run : Type u} {Y : Type v}
    (runs : Beh Run) (observe : Run → Outcome Y)
    (reported : Beh (Outcome Y)) : Prop :=
  ∀ o, reported o → ∃ r, runs r ∧ observe r = o

theorem must_return_defined {Y : Type u} {b : Beh (Outcome Y)}
    (h : MustReturn b) : AllDefined b := by
  intro o ho
  obtain ⟨y, he⟩ := h o ho
  cases he
  exact True.intro

theorem reported_total_runs {Run : Type u} {Y : Type v}
    {runs : Beh Run} {observe : Run → Outcome Y} {reported : Beh (Outcome Y)}
    (ha : ExecutionAdequate runs observe reported)
    (hs : ExecutionSound runs observe reported)
    (hn : HasBehavior reported) (ht : MustReturn reported) :
    HasBehavior runs ∧ ∀ r, runs r → IsReturn (observe r) := by
  obtain ⟨o, ho⟩ := hn
  obtain ⟨r, hr, _⟩ := hs o ho
  exact ⟨⟨r, hr⟩, fun r' h => ht (observe r') (ha r' h)⟩

/-- Coverage and a return-tag relation are mandatory for this pure realization contract. -/
def TotalRealizes {D : Type u} {I : Type i} {Y : Type v} {Z : Type w}
    (f : D → Y) (pre : D → Prop) (valid : I → Prop)
    (enc : D → I → Prop) (target : I → Beh (Outcome Z))
    (rel : Y → Z → Prop) : Prop :=
  ConfigCoverage pre valid enc ∧
  (∀ d x, pre d → enc d x → valid x →
    HasBehavior (target x) ∧ Satisfies (target x) (ReturnRelated rel (f d)))

theorem total_realizes_returns {D : Type u} {I : Type i} {Y : Type v} {Z : Type w}
    {f : D → Y} {pre : D → Prop} {valid : I → Prop}
    {enc : D → I → Prop} {target : I → Beh (Outcome Z)} {rel : Y → Z → Prop}
    (h : TotalRealizes f pre valid enc target rel) :
    ∀ d x, pre d → enc d x → valid x →
      HasBehavior (target x) ∧ MustReturn (target x) ∧ AllDefined (target x) := by
  intro d x hd he hv
  obtain ⟨hn, hall⟩ := h.2 d x hd he hv
  have ht : MustReturn (target x) := by
    intro o ho
    obtain ⟨z, hz, _⟩ := hall o ho
    exact ⟨z, hz⟩
  exact ⟨hn, ht, must_return_defined ht⟩

theorem total_realizes_property {D : Type u} {I : Type i} {Y : Type v} {Z : Type w}
    {f : D → Y} {pre : D → Prop} {valid : I → Prop}
    {enc : D → I → Prop} {target : I → Beh (Outcome Z)} {rel : Y → Z → Prop}
    {spec : D → Y → Prop} {post : D → Z → Prop}
    (h : TotalRealizes f pre valid enc target rel)
    (hs : ∀ d, pre d → spec d (f d))
    (bridge : ∀ d y z, spec d y → rel y z → post d z) :
    ∀ d x, pre d → enc d x → valid x →
      HasBehavior (target x) ∧
      Satisfies (target x) (fun o => ∃ z, o = .returned z ∧ post d z) := by
  intro d x hd he hv
  obtain ⟨hn, hall⟩ := h.2 d x hd he hv
  refine ⟨hn, ?_⟩
  intro o ho
  obtain ⟨z, hz, hr⟩ := hall o ho
  exact ⟨z, hz, bridge d (f d) z (hs d hd) hr⟩

/-- Apply semantic totality to a separately supplied exact maximal-run model. -/
theorem total_realizes_actual_runs {D : Type u} {I : Type i} {Y : Type v}
    {Z : Type w} {Run : Type j}
    {f : D → Y} {pre : D → Prop} {valid : I → Prop}
    {enc : D → I → Prop} {target : I → Beh (Outcome Z)} {rel : Y → Z → Prop}
    {runs : I → Beh Run} {observe : Run → Outcome Z}
    (h : TotalRealizes f pre valid enc target rel)
    (ha : ∀ x, valid x → ExecutionAdequate (runs x) observe (target x))
    (hs : ∀ x, valid x → ExecutionSound (runs x) observe (target x)) :
    ∀ x, valid x → HasBehavior (runs x) ∧ ∀ r, runs x r → IsReturn (observe r) := by
  intro x hv
  obtain ⟨d, hd, he⟩ := h.1.2 x hv
  obtain ⟨hn, ht, _⟩ := total_realizes_returns h d x hd he hv
  exact reported_total_runs (ha x hv) (hs x hv) hn ht

/-! T2: elementary type-indexed representation relations for pure values. -/

def ProductRelated {A : Type u} {B : Type v} {C : Type w} {D : Type i}
    (r : A → C → Prop) (s : B → D → Prop) :
    (A × B) → (C × D) → Prop :=
  fun x y => r x.1 y.1 ∧ s x.2 y.2

def encodeBool : Bool → Nat
  | false => 0
  | true => 1

def BoolRep (b : Bool) (n : Nat) : Prop := n = encodeBool b

def ValidBool (n : Nat) : Prop := n = 0 ∨ n = 1

theorem bool_coverage : ConfigCoverage (fun (_ : Bool) => True) ValidBool BoolRep := by
  constructor
  · intro b _
    cases b
    · exact ⟨0, Or.inl rfl, rfl⟩
    · exact ⟨1, Or.inr rfl, rfl⟩
  · intro n h
    cases h with
    | inl h => exact ⟨false, True.intro, h⟩
    | inr h => exact ⟨true, True.intro, h⟩

inductive RepType where
  | boolean
  | product (a b : RepType)
  | arrow (a b : RepType)

def LogicalValue : RepType → Type
  | .boolean => Bool
  | .product a b => LogicalValue a × LogicalValue b
  | .arrow a b => LogicalValue a → LogicalValue b

def EncodedValue : RepType → Type
  | .boolean => Nat
  | .product a b => EncodedValue a × EncodedValue b
  | .arrow a b => EncodedValue a → EncodedValue b

def ValueRelated : (t : RepType) → LogicalValue t → EncodedValue t → Prop
  | .boolean => BoolRep
  | .product a b => ProductRelated (ValueRelated a) (ValueRelated b)
  | .arrow a b => FunctionRelated (ValueRelated a) (ValueRelated b)

def encodedNot (n : Nat) : Nat := if n = 0 then 1 else 0

theorem bool_not_related :
    ValueRelated (.arrow .boolean .boolean) Bool.not encodedNot := by
  change ∀ b n, BoolRep b n → BoolRep (!b) (encodedNot n)
  intro b n h
  cases b
  · have he : n = 0 := h
    subst n
    simp [BoolRep, encodedNot, encodeBool]
  · have he : n = 1 := h
    subst n
    simp [BoolRep, encodedNot, encodeBool]

theorem bool_product_related (a b : Bool) :
    ValueRelated (.product .boolean .boolean) (a, b) (encodeBool a, encodeBool b) := by
  exact ⟨rfl, rfl⟩

/-! T2: finite contract validator (not a compiler or a target-language model).
Source is a Boolean function selector; target is an independently supplied table. -/

def boolFunction (flip : Bool) (b : Bool) : Bool := if flip then !b else b

def tableEval (table : Nat × Nat) (n : Nat) : Outcome Nat :=
  if n = 0 then .returned table.1
  else if n = 1 then .returned table.2
  else .error

def TableGood (flip : Bool) (table : Nat × Nat) : Prop :=
  TotalRealizes (boolFunction flip) (fun _ => True) ValidBool BoolRep
    (fun n o => o = tableEval table n) BoolRep

/-- Certificate binds the source selector; the checker inspects both output entries. -/
def tableCheck (flip : Bool) (table : Nat × Nat) (cert : Bool) : Bool :=
  decide (cert = flip ∧
    table.1 = encodeBool (boolFunction flip false) ∧
    table.2 = encodeBool (boolFunction flip true))

theorem table_check_sound : ValidatorSound tableCheck TableGood := by
  intro flip table cert hc
  have h : cert = flip ∧ table.1 = encodeBool (boolFunction flip false) ∧
      table.2 = encodeBool (boolFunction flip true) := of_decide_eq_true hc
  refine ⟨bool_coverage, ?_⟩
  intro b n _ he _
  refine ⟨⟨tableEval table n, rfl⟩, ?_⟩
  intro o ho
  cases b
  · have hn : n = 0 := he
    subst n
    refine ⟨table.1, ?_, h.2.1⟩
    simpa [tableEval, encodeBool] using ho
  · have hn : n = 1 := he
    subst n
    refine ⟨table.2, ?_, h.2.2⟩
    simpa [tableEval, encodeBool] using ho

theorem table_accepts_not : tableCheck true (1, 0) true = true := by decide
theorem table_accepts_id : tableCheck false (0, 1) false = true := by decide
theorem table_rejects_changed_entry : tableCheck true (1, 1) true = false := by decide
theorem table_rejects_wrong_source : tableCheck false (1, 0) true = false := by decide
theorem table_rejects_invalid_value : tableCheck true (2, 0) true = false := by decide
theorem table_invalid_input_error : tableEval (1, 0) 2 = .error := by decide
theorem table_not_good : TableGood true (1, 0) :=
  table_check_sound true (1, 0) true table_accepts_not


/-- Accepted table refines the original selector on each related valid input,
not just a separately generated model. -/
theorem table_acceptance_refines (flip : Bool) (table : Nat × Nat) (cert : Bool)
    (h : tableCheck flip table cert = true) :
    ∀ b n, BoolRep b n → ValidBool n →
      Refines (ReturnRelated BoolRep)
        (fun y => y = boolFunction flip b) (fun o => o = tableEval table n) := by
  intro b n hb hv o ho
  have hg : TableGood flip table := table_check_sound flip table cert h
  exact ⟨boolFunction flip b, rfl, (hg.2 b n True.intro hb hv).2 o ho⟩

/-- One-step closed table machine: from the sole start configuration to a final
outcome. No outgoing step from a finished configuration. -/
def TableStep (table : Nat × Nat) (n : Nat) :
    Option (Outcome Nat) → Option (Outcome Nat) → Prop :=
  fun s t => s = none ∧ t = some (tableEval table n)

theorem table_step_exists (table : Nat × Nat) (n : Nat) :
    ∃ t, TableStep table n none t :=
  ⟨some (tableEval table n), rfl, rfl⟩

theorem table_final_no_step (table : Nat × Nat) (n : Nat) (o : Outcome Nat) :
    ¬ ∃ t, TableStep table n (some o) t := by
  rintro ⟨t, h, _⟩
  cases h

/-- A maximal run in this one-step machine is represented by its final outcome.
The initial step exists and all reachable successors are final. -/
def TableRuns (table : Nat × Nat) (n : Nat) : Beh (Outcome Nat) :=
  fun o => TableStep table n none (some o)

theorem table_runs_adequate (table : Nat × Nat) (n : Nat) :
    ExecutionAdequate (TableRuns table n) id (fun o => o = tableEval table n) := by
  intro o h
  have he : some o = some (tableEval table n) := h.2
  cases he
  rfl

theorem table_runs_sound (table : Nat × Nat) (n : Nat) :
    ExecutionSound (TableRuns table n) id (fun o => o = tableEval table n) := by
  intro o h
  exact ⟨o, ⟨rfl, congrArg some h⟩, rfl⟩

theorem checked_table_all_runs_return (flip : Bool) (table : Nat × Nat) (cert : Bool)
    (h : tableCheck flip table cert = true) :
    ∀ n, ValidBool n → HasBehavior (TableRuns table n) ∧
      ∀ o, TableRuns table n o → IsReturn o := by
  exact total_realizes_actual_runs (table_check_sound flip table cert h)
    (fun n _ => table_runs_adequate table n)
    (fun n _ => table_runs_sound table n)

/-! Counterexamples N4–N9, N12; theorem statements expose missing premises. -/

theorem empty_domain_vacuous :
    (∀ b : Bool, False → b = true) ∧
    ¬ HasBehavior (fun (_ : Bool) => False) := by
  exact ⟨fun _ h => False.elim h, empty_has_no_behavior⟩

theorem empty_link_no_coverage :
    ¬ ConfigCoverage (fun (_ : Unit) => True) (fun (_ : Unit) => True)
      (fun _ _ => False) := by
  intro h
  obtain ⟨_, _, hf⟩ := h.1 () True.intro
  exact hf

theorem incompatible_inputs :
    (∃ b : Bool, b = false) ∧ (∃ b : Bool, b = true) ∧
    ¬ InputFactors (fun (_ : Unit) (b : Bool) => b = false)
      (fun (b : Bool) (_ : Unit) => b = true) (fun _ _ => True) := by
  refine ⟨⟨false, rfl⟩, ⟨true, rfl⟩, ?_⟩
  intro h
  obtain ⟨b, hb, ht⟩ := h () () True.intro
  have bad : false = true := hb.symm.trans ht
  cases bad

theorem admission_transfer_necessary :
    PassCorrect (fun (_ : Unit) (_ : Unit) (b : Bool) => b = false)
      (fun (_ : Unit) (_ : Unit) (b : Bool) => b = false)
      (fun _ _ => True) Eq some ∧
    PassCorrect (fun (_ : Unit) (_ : Unit) (b : Bool) => b = false)
      (fun (_ : Unit) (_ : Unit) (b : Bool) => b = true)
      (fun _ _ => False) Eq some ∧
    ¬ PassCorrect (fun (_ : Unit) (_ : Unit) (b : Bool) => b = false)
      (fun (_ : Unit) (_ : Unit) (b : Bool) => b = true)
      (fun _ _ => True) Eq (composePass some some) := by
  refine ⟨?_, ?_, ?_⟩
  · intro p q h x hx
    exact refines_refl _
  · intro p q h x hx
    exact False.elim hx
  · intro h
    have hr := h () () rfl () True.intro
    obtain ⟨b, hb, ht⟩ := hr true rfl
    have bad : false = true := hb.symm.trans ht
    cases bad

theorem hidden_divergence :
    HasBehavior (fun o : Outcome Unit => o = .returned ()) ∧
    MustReturn (fun o : Outcome Unit => o = .returned ()) ∧
    ¬ ExecutionAdequate (fun (_ : Bool) => True)
      (fun b => if b then Outcome.diverged else Outcome.returned ())
      (fun o => o = .returned ()) := by
  refine ⟨⟨.returned (), rfl⟩, ?_, ?_⟩
  · intro o ho
    exact ⟨(), ho⟩
  · intro h
    have bad : Outcome.diverged = Outcome.returned () := h true True.intro
    cases bad

theorem refinement_allows_undefined :
    Refines (fun (_ : Outcome Unit) (_ : Outcome Unit) => True)
      (fun o => o = .returned ()) (fun o => o = .undefined) ∧
    ¬ AllDefined (fun o : Outcome Unit => o = .undefined) := by
  constructor
  · intro o _
    exact ⟨.returned (), rfl, True.intro⟩
  · intro h
    exact h .undefined rfl

theorem filtered_errors_hidden :
    ObsEq (fun o : Outcome Unit => o = .returned ())
      (fun o => (o = .returned () ∨ o = .error) ∧ IsReturn o) ∧
    ¬ MustReturn (fun o : Outcome Unit => o = .returned () ∨ o = .error) := by
  constructor
  · intro o
    constructor
    · intro h
      exact ⟨Or.inl h, ⟨(), h⟩⟩
    · intro h
      cases h.1 with
      | inl he => exact he
      | inr he =>
        obtain ⟨y, hy⟩ := h.2
        have bad : Outcome.error = Outcome.returned y := he.symm.trans hy
        cases bad
  · intro h
    obtain ⟨y, hy⟩ := h .error (Or.inr rfl)
    cases hy

theorem vacuous_validators :
    ValidatorSound (fun (_ _ _ : Unit) => true) (fun _ _ => True) ∧
    ValidatorSound (fun (_ _ _ : Unit) => false) (fun _ _ => False) := by
  constructor
  · intro _ _ _ _
    exact True.intro
  · intro _ _ _ h
    cases h


/-! T2 adversarial review: strengthen usable passes without changing the weaker
refinement contract. Successful outputs and advertised configurations are scoped. -/

def PassSupport {P : Type u} {Q : Type v} {I : Type i} {J : Type j} {B : Type b}
    (t : Semantics Q J B) (asrc : P → I → Prop) (atgt : Q → J → Prop)
    (link : I → J → Prop) (good : Q → J → B → Prop)
    (f : P → Option Q) : Prop :=
  ∀ p q, f p = some q →
    HasBehavior (asrc p) ∧ ConfigCoverage (asrc p) (atgt q) link ∧
    ∀ y, atgt q y → HasBehavior (t q y) ∧ Satisfies (t q y) (good q y)

def SupportedPass {P : Type u} {Q : Type v} {I : Type i} {J : Type j}
    {A : Type a} {B : Type b}
    (s : Semantics P I A) (t : Semantics Q J B)
    (asrc : P → I → Prop) (atgt : Q → J → Prop)
    (link : I → J → Prop) (rel : I → J → A → B → Prop)
    (good : Q → J → B → Prop) (f : P → Option Q) : Prop :=
  HeteroPassCorrect s t asrc atgt link rel f ∧
    PassSupport t asrc atgt link good f

theorem supported_pass_comp {P : Type u} {Q : Type v} {R : Type w}
    {I : Type i} {J : Type j} {K : Type k}
    {A : Type a} {B : Type b} {C : Type c}
    {s : Semantics P I A} {t : Semantics Q J B} {z : Semantics R K C}
    {asrc : P → I → Prop} {amid : Q → J → Prop} {atgt : R → K → Prop}
    {l : I → J → Prop} {m : J → K → Prop}
    {r : I → J → A → B → Prop} {q : J → K → B → C → Prop}
    {gmid : Q → J → B → Prop} {gout : R → K → C → Prop}
    {f : P → Option Q} {g : Q → Option R}
    (hf : SupportedPass s t asrc amid l r gmid f)
    (hg : SupportedPass t z amid atgt m q gout g) :
    SupportedPass s z asrc atgt (RelComp l m)
      (ConfigRelComp l m r q) gout (composePass f g) := by
  refine ⟨hetero_pass_comp hf.1 hg.1 (composite_input_factors l m), ?_⟩
  intro p out hout
  cases hm : f p with
  | none => simp [composePass, hm] at hout
  | some mid =>
    have hgo : g mid = some out := by simpa [composePass, hm] using hout
    obtain ⟨hn, hc₁, _⟩ := hf.2 p mid hm
    obtain ⟨_, hc₂, htotal⟩ := hg.2 mid out hgo
    exact ⟨hn, coverage_comp hc₁ hc₂, htotal⟩

/-- On success, at least one advertised target configuration exists.
This is not compiler completeness: success is still a premise. -/
theorem support_has_target {P : Type u} {Q : Type v} {I : Type i} {J : Type j}
    {B : Type b} {t : Semantics Q J B}
    {asrc : P → I → Prop} {atgt : Q → J → Prop}
    {link : I → J → Prop} {good : Q → J → B → Prop}
    {f : P → Option Q} {p : P} {q : Q}
    (h : PassSupport t asrc atgt link good f) (hs : f p = some q) :
    ∃ y, atgt q y ∧ HasBehavior (t q y) := by
  obtain ⟨⟨x, hx⟩, hc, ht⟩ := h p q hs
  obtain ⟨y, hy, _⟩ := hc.1 x hx
  exact ⟨y, hy, (ht y hy).1⟩

/-- A requested source domain is a separate, explicit compiler availability promise. -/
def PassAvailable {P : Type u} {Q : Type v}
    (requested : P → Prop) (f : P → Option Q) : Prop :=
  ∀ p, requested p → ∃ q, f p = some q

theorem available_comp {P : Type u} {Q : Type v} {R : Type w}
    {req : P → Prop} {reqMid : Q → Prop}
    {f : P → Option Q} {g : Q → Option R}
    (hf : PassAvailable req f) (hg : PassAvailable reqMid g)
    (transfer : ∀ p q, req p → f p = some q → reqMid q) :
    PassAvailable req (composePass f g) := by
  intro p hp
  obtain ⟨q, hq⟩ := hf p hp
  obtain ⟨z, hz⟩ := hg q (transfer p q hp hq)
  exact ⟨z, by simpa [composePass, hq] using hz⟩

theorem empty_coverage_vacuous :
    ConfigCoverage (fun (_ : Unit) => False) (fun (_ : Unit) => False)
      (fun _ _ => False) ∧ ¬ HasBehavior (fun (_ : Unit) => False) := by
  refine ⟨⟨?_, ?_⟩, empty_has_no_behavior⟩
  · intro x h
    exact False.elim h
  · intro y h
    exact False.elim h

theorem refusing_pass_vacuous :
    PassSupport (fun (_ : Unit) (_ : Unit) (_ : Unit) => False)
      (fun (_ : Unit) (_ : Unit) => True) (fun _ _ => True)
      Eq (fun _ _ _ => True) (fun _ => none) ∧
    ¬ PassAvailable (fun (_ : Unit) => True) (fun (_ : Unit) => (none : Option Unit)) := by
  constructor
  · intro p q h
    cases h
  · intro h
    obtain ⟨q, hq⟩ := h () True.intro
    cases hq

theorem empty_target_pass_not_supported :
    HeteroPassCorrect
      (fun (_ : Unit) (_ : Unit) (b : Bool) => b = true)
      (fun (_ : Unit) (_ : Unit) (_ : Bool) => False)
      (fun _ _ => True) (fun _ _ => True) Eq (fun _ _ => Eq) some ∧
    ¬ PassSupport
      (fun (_ : Unit) (_ : Unit) (_ : Bool) => False)
      (fun (_ : Unit) (_ : Unit) => True) (fun _ _ => True)
      Eq (fun _ _ _ => True) some := by
  constructor
  · intro p q h x y hx hxy
    exact ⟨True.intro, empty_refines Eq _⟩
  · intro h
    obtain ⟨_, _, ht⟩ := h () () rfl
    obtain ⟨b, hb⟩ := (ht () True.intro).1
    exact hb

/-! Preserve actual returned values, not merely a return tag. -/

def DecodesRelation {Y : Type u} {Z : Type v}
    (r : Y → Z → Prop) (decode : Z → Option Y) : Prop :=
  ∀ y z, r y z → decode z = some y

theorem decoded_relation_unique {Y : Type u} {Z : Type v}
    {r : Y → Z → Prop} {decode : Z → Option Y}
    (h : DecodesRelation r decode) {y₁ y₂ : Y} {z : Z}
    (h₁ : r y₁ z) (h₂ : r y₂ z) : y₁ = y₂ := by
  have he : some y₁ = some y₂ := (h y₁ z h₁).symm.trans (h y₂ z h₂)
  cases he
  rfl

theorem total_realizes_decoded_runs {D : Type u} {I : Type i} {Y : Type v}
    {Z : Type w} {Run : Type j}
    {f : D → Y} {pre : D → Prop} {valid : I → Prop}
    {enc : D → I → Prop} {target : I → Beh (Outcome Z)} {rel : Y → Z → Prop}
    {runs : I → Beh Run} {observe : Run → Outcome Z} {decode : Z → Option Y}
    (h : TotalRealizes f pre valid enc target rel)
    (hd : DecodesRelation rel decode)
    (ha : ∀ x, valid x → ExecutionAdequate (runs x) observe (target x))
    (hs : ∀ x, valid x → ExecutionSound (runs x) observe (target x)) :
    ∀ d x, pre d → valid x → enc d x →
      HasBehavior (runs x) ∧
      ∀ r, runs x r → ∃ z, observe r = .returned z ∧ decode z = some (f d) := by
  intro d x hp hv he
  obtain ⟨hn, hall⟩ := h.2 d x hp he hv
  obtain ⟨o, ho⟩ := hn
  obtain ⟨r, hr, _⟩ := hs x hv o ho
  refine ⟨⟨r, hr⟩, ?_⟩
  intro run hrun
  obtain ⟨z, hz, hrel⟩ := hall (observe run) (ha x hv run hrun)
  exact ⟨z, hz, hd (f d) z hrel⟩

theorem broad_relation_not_decodable :
    ¬ ∃ decode : Unit → Option Bool,
      DecodesRelation (fun (_ : Bool) (_ : Unit) => True) decode := by
  rintro ⟨decode, h⟩
  have bad : false = true := decoded_relation_unique h (z := ()) True.intro True.intro
  cases bad

/-- Coverage by itself does not prevent representation aliases. -/
theorem coverage_allows_aliasing :
    ConfigCoverage (fun (_ : Bool) => True) (fun (_ : Unit) => True)
      (fun _ _ => True) ∧
    (∃ x y : Bool, x ≠ y ∧ (fun (_ : Bool) (_ : Unit) => True) x () ∧
      (fun (_ : Bool) (_ : Unit) => True) y ()) := by
  refine ⟨⟨?_, ?_⟩, ⟨false, true, ?_, True.intro, True.intro⟩⟩
  · intro x _
    exact ⟨(), True.intro, True.intro⟩
  · intro y _
    exact ⟨false, True.intro, True.intro⟩
  · intro h
    cases h

theorem defined_not_must_return :
    AllDefined (fun o : Outcome Unit => o = .diverged) ∧
    ¬ MustReturn (fun o : Outcome Unit => o = .diverged) := by
  constructor
  · intro o h
    cases h
    exact True.intro
  · intro h
    obtain ⟨v, hv⟩ := h .diverged rfl
    cases hv

theorem adequate_report_can_invent_runs :
    ExecutionAdequate (fun (_ : Unit) => False) (fun _ => Outcome.returned ())
      (fun o => o = Outcome.returned ()) ∧
    HasBehavior (fun o : Outcome Unit => o = .returned ()) ∧
    ¬ ExecutionSound (fun (_ : Unit) => False) (fun _ => Outcome.returned ())
      (fun o => o = Outcome.returned ()) := by
  refine ⟨?_, ⟨.returned (), rfl⟩, ?_⟩
  · intro r h
    exact False.elim h
  · intro h
    obtain ⟨_, hr, _⟩ := h (.returned ()) rfl
    exact hr

/-! Strengthen the finite validator: exact selector binding, completeness and
all invalid inputs, plus a supported/available successful pass instantiation. -/

def ValidatorComplete {P : Type u} {Q : Type v} {Cert : Type w}
    (check : P → Q → Cert → Bool) (good : P → Q → Prop) : Prop :=
  ∀ p q, good p q → ∃ c, check p q c = true

def decodeBool (n : Nat) : Option Bool :=
  if n = 0 then some false else if n = 1 then some true else none

theorem bool_rep_decodes : DecodesRelation BoolRep decodeBool := by
  intro b n h
  cases b
  · have hn : n = 0 := h
    rw [hn]
    rfl
  · have hn : n = 1 := h
    rw [hn]
    rfl

theorem table_check_binding (flip : Bool) (table : Nat × Nat) (cert : Bool)
    (h : tableCheck flip table cert = true) : cert = flip := by
  have hc : cert = flip ∧ table.1 = encodeBool (boolFunction flip false) ∧
      table.2 = encodeBool (boolFunction flip true) := of_decide_eq_true h
  exact hc.1

theorem table_check_complete : ValidatorComplete tableCheck TableGood := by
  intro flip table h
  have h₀ := (h.2 false 0 True.intro rfl (Or.inl rfl)).2
    (.returned table.1) (by simp [tableEval])
  have h₁ := (h.2 true 1 True.intro rfl (Or.inr rfl)).2
    (.returned table.2) (by simp [tableEval])
  obtain ⟨v₀, hv₀, hr₀⟩ := h₀
  obtain ⟨v₁, hv₁, hr₁⟩ := h₁
  have he₀ : table.1 = v₀ := by
    cases hv₀
    rfl
  have he₁ : table.2 = v₁ := by
    cases hv₁
    rfl
  have e₀ : table.1 = encodeBool (boolFunction flip false) := he₀.trans hr₀
  have e₁ : table.2 = encodeBool (boolFunction flip true) := he₁.trans hr₁
  exact ⟨flip, decide_eq_true ⟨rfl, e₀, e₁⟩⟩

theorem table_check_iff (flip : Bool) (table : Nat × Nat) :
    (∃ cert, tableCheck flip table cert = true) ↔ TableGood flip table := by
  constructor
  · rintro ⟨cert, h⟩
    exact table_check_sound flip table cert h
  · exact table_check_complete flip table

theorem table_invalid_inputs_error (table : Nat × Nat) (n : Nat)
    (h : ¬ ValidBool n) : tableEval table n = .error := by
  have h₀ : n ≠ 0 := fun he => h (Or.inl he)
  have h₁ : n ≠ 1 := fun he => h (Or.inr he)
  simp [tableEval, h₀, h₁]

theorem checked_table_decoded_runs (flip : Bool) (table : Nat × Nat) (cert : Bool)
    (h : tableCheck flip table cert = true) :
    ∀ b n, ValidBool n → BoolRep b n →
      HasBehavior (TableRuns table n) ∧
      ∀ o, TableRuns table n o → ∃ z, o = .returned z ∧
        decodeBool z = some (boolFunction flip b) := by
  intro b n hv he
  exact total_realizes_decoded_runs (table_check_sound flip table cert h)
    bool_rep_decodes (fun n _ => table_runs_adequate table n)
    (fun n _ => table_runs_sound table n) b n True.intro hv he


/-- The source selector is fixed independently of the candidate table and certificate. -/
def tableValidatedPass (table : Nat × Nat) (cert : Bool) (flip : Bool) :
    Option (Nat × Nat) := validated tableCheck flip table cert

theorem table_validated_supported (table : Nat × Nat) (cert : Bool) :
    SupportedPass
      (fun (p : Bool) (b : Bool) (o : Bool) => o = boolFunction p b)
      (fun (q : Nat × Nat) (n : Nat) (o : Outcome Nat) => o = tableEval q n)
      (fun _ _ => True) (fun _ n => ValidBool n) BoolRep
      (fun _ _ => ReturnRelated BoolRep) (fun _ _ => IsReturn)
      (tableValidatedPass table cert) := by
  constructor
  · intro p q hs x y _ hlink
    have hg : TableGood p q := validated_sound table_check_sound hs
    have hv : ValidBool y := by
      cases x
      · exact Or.inl hlink
      · exact Or.inr hlink
    refine ⟨hv, ?_⟩
    intro o ho
    exact ⟨boolFunction p x, rfl, (hg.2 x y True.intro hlink hv).2 o ho⟩
  · intro p q hs
    have hg : TableGood p q := validated_sound table_check_sound hs
    refine ⟨⟨false, True.intro⟩, hg.1, ?_⟩
    intro y hy
    obtain ⟨x, _, hx⟩ := hg.1.2 y hy
    obtain ⟨hn, ht, _⟩ := total_realizes_returns hg x y True.intro hx hy
    exact ⟨hn, ht⟩

def canonicalBoolTable (flip : Bool) : Nat × Nat :=
  (encodeBool (boolFunction flip false), encodeBool (boolFunction flip true))

theorem canonical_table_available (flip : Bool) :
    PassAvailable (fun b => b = flip) (tableValidatedPass (canonicalBoolTable flip) flip) := by
  intro b hb
  subst b
  exact ⟨canonicalBoolTable flip, by cases flip <;> rfl⟩

/-- For this concrete encoding, related inputs cannot represent two different
logical values. Other representation schemes must establish their own lemma. -/
theorem bool_rep_unique (b₁ b₂ : Bool) (n : Nat)
    (h₁ : BoolRep b₁ n) (h₂ : BoolRep b₂ n) : b₁ = b₂ :=
  decoded_relation_unique bool_rep_decodes h₁ h₂

/-! Finite counterexamples to stronger security and simulation claims. -/

def SamePublicBehaviors (s : Bool → Beh Bool) : Prop :=
  ∀ a b, ObsEq (s a) (s b)

theorem refinement_can_break_noninterference :
    SamePublicBehaviors (fun (_ : Bool) (_ : Bool) => True) ∧
    (∀ secret : Bool, Refines Eq (fun (_ : Bool) => True) (fun o => o = secret)) ∧
    ¬ SamePublicBehaviors (fun (secret : Bool) (o : Bool) => o = secret) := by
  refine ⟨?_, ?_, ?_⟩
  · intro a b o
    exact Iff.rfl
  · intro secret o _
    exact ⟨o, True.intro, rfl⟩
  · intro h
    have bad : false = true := (h false true false).mp rfl
    cases bad

/-- A one-way matching of source terminal possibilities into target possibilities
does not rule out additional target behaviors. Not a full simulation calculus. -/
theorem forward_matching_not_refinement :
    Refines Eq (fun (_ : Bool) => True) (fun b => b = false) ∧
    ¬ Refines Eq (fun b : Bool => b = false) (fun (_ : Bool) => True) := by
  constructor
  · intro b _
    exact ⟨b, True.intro, rfl⟩
  · intro h
    obtain ⟨b, hb, he⟩ := h true True.intro
    have bad : false = true := hb.symm.trans he
    cases bad


/-- Explicit one-step systems share an identity matching, but the target
admits an extra terminal result. -/
def BranchStep (allowed : Beh Bool) (s t : Option Bool) : Prop :=
  s = none ∧ ∃ b, allowed b ∧ t = some b

theorem forward_steps_not_backward :
    (∀ s t, BranchStep (fun b => b = false) s t →
      BranchStep (fun _ => True) s t) ∧
    (∃ s t, BranchStep (fun _ => True) s t ∧
      ¬ BranchStep (fun b => b = false) s t) := by
  constructor
  · intro s t h
    obtain ⟨hs, b, _, ht⟩ := h
    exact ⟨hs, b, True.intro, ht⟩
  · refine ⟨none, some true, ⟨rfl, true, True.intro, rfl⟩, ?_⟩
    rintro ⟨_, b, hb, he⟩
    cases hb
    cases he

def LoopStep (_ _ : Unit) : Prop := True

def HaltStep (_ _ : Unit) : Prop := False

def StutterMatch (_ _ : Unit) : Prop := True

/-- An explicit infinite source path can be matched by zero target steps.
A strict rank cannot decrease at its self-loop. This is a counterexample to
using an unrestricted local stutter condition as a divergence guarantee. -/
theorem stuttering_needs_progress :
    (∃ path : Nat → Unit, ∀ n, LoopStep (path n) (path (n + 1))) ∧
    (∀ s s' t, LoopStep s s' → StutterMatch s t →
      ∃ t', (t = t' ∨ HaltStep t t') ∧ StutterMatch s' t') ∧
    (¬ ∃ s t, HaltStep s t) ∧
    ¬ ∃ rank : Unit → Nat, ∀ s s', LoopStep s s' → rank s' < rank s := by
  refine ⟨⟨fun _ => (), fun _ => True.intro⟩, ?_, ?_, ?_⟩
  · intro s s' t _ _
    exact ⟨t, Or.inl rfl, True.intro⟩
  · rintro ⟨_, _, h⟩
    exact h
  · rintro ⟨rank, h⟩
    exact Nat.lt_irrefl _ (h () () True.intro)

end ProofScript.Theory
