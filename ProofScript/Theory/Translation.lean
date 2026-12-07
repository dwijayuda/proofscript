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

end ProofScript.Theory
