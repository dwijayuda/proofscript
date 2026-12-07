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

end ProofScript.Theory
