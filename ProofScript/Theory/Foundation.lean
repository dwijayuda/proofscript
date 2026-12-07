import Lean

/-! Relational observations. Refinement alone deliberately does not imply progress. -/
namespace ProofScript.Theory

universe u v w

def Beh (A : Type u) := A → Prop

def Refines {A : Type u} {B : Type v}
    (r : A → B → Prop) (s : Beh A) (t : Beh B) : Prop :=
  ∀ b, t b → ∃ a, s a ∧ r a b

def RelComp {A : Type u} {B : Type v} {C : Type w}
    (r : A → B → Prop) (q : B → C → Prop) : A → C → Prop :=
  fun a c => ∃ b, r a b ∧ q b c

def Image {A : Type u} {B : Type v}
    (r : A → B → Prop) (s : Beh A) : Beh B :=
  fun b => ∃ a, s a ∧ r a b

def ObsEq {A : Type u} (s t : Beh A) : Prop :=
  ∀ a, s a ↔ t a

def HasBehavior {A : Type u} (s : Beh A) : Prop :=
  ∃ a, s a

def Satisfies {A : Type u} (s : Beh A) (p : A → Prop) : Prop :=
  ∀ a, s a → p a

theorem refines_refl {A : Type u} (s : Beh A) : Refines Eq s s := by
  intro a ha
  exact ⟨a, ha, rfl⟩

theorem refines_comp {A : Type u} {B : Type v} {C : Type w}
    {r : A → B → Prop} {q : B → C → Prop}
    {s : Beh A} {t : Beh B} {z : Beh C}
    (h₁ : Refines r s t) (h₂ : Refines q t z) :
    Refines (RelComp r q) s z := by
  intro c hc
  obtain ⟨b, hb, hbc⟩ := h₂ c hc
  obtain ⟨a, ha, hab⟩ := h₁ b hb
  exact ⟨a, ha, ⟨b, hab, hbc⟩⟩

theorem refines_property {A : Type u} {B : Type v}
    {r : A → B → Prop} {s : Beh A} {t : Beh B}
    {p : A → Prop} {q : B → Prop}
    (h : Refines r s t) (hp : Satisfies s p)
    (bridge : ∀ a b, r a b → p a → q b) : Satisfies t q := by
  intro b hb
  obtain ⟨a, ha, hab⟩ := h b hb
  exact bridge a b hab (hp a ha)

theorem refines_nonempty_source {A : Type u} {B : Type v}
    {r : A → B → Prop} {s : Beh A} {t : Beh B}
    (h : Refines r s t) (ht : HasBehavior t) : HasBehavior s := by
  obtain ⟨b, hb⟩ := ht
  obtain ⟨a, ha, _⟩ := h b hb
  exact ⟨a, ha⟩

theorem image_comp {A : Type u} {B : Type v} {C : Type w}
    (r : A → B → Prop) (q : B → C → Prop) (s : Beh A) :
    ObsEq (Image (RelComp r q) s) (Image q (Image r s)) := by
  intro c
  constructor
  · rintro ⟨a, ha, b, hab, hbc⟩
    exact ⟨b, ⟨a, ha, hab⟩, hbc⟩
  · rintro ⟨b, ⟨a, ha, hab⟩, hbc⟩
    exact ⟨a, ha, ⟨b, hab, hbc⟩⟩

theorem obsEq_refl {A : Type u} (s : Beh A) : ObsEq s s := by
  intro a
  exact Iff.rfl

theorem obsEq_symm {A : Type u} {s t : Beh A}
    (h : ObsEq s t) : ObsEq t s := by
  intro a
  exact (h a).symm

theorem obsEq_trans {A : Type u} {s t z : Beh A}
    (h₁ : ObsEq s t) (h₂ : ObsEq t z) : ObsEq s z := by
  intro a
  exact (h₁ a).trans (h₂ a)

theorem obsEq_iff_mutual_refinement {A : Type u} (s t : Beh A) :
    ObsEq s t ↔ Refines Eq s t ∧ Refines Eq t s := by
  constructor
  · intro h
    constructor
    · intro a ha
      exact ⟨a, (h a).mpr ha, rfl⟩
    · intro a ha
      exact ⟨a, (h a).mp ha, rfl⟩
  · rintro ⟨h₁, h₂⟩ a
    constructor
    · intro ha
      obtain ⟨b, hb, he⟩ := h₂ a ha
      cases he
      exact hb
    · intro ha
      obtain ⟨b, hb, he⟩ := h₁ a ha
      cases he
      exact hb

/-- Compare images in a common observation domain, not raw heterogeneous values. -/
theorem witness_equivalence {O : Type u} {s t w₁ w₂ : Beh O}
    (hs : ObsEq s w₁) (ht : ObsEq t w₂)
    (hw : ObsEq w₁ w₂) : ObsEq s t :=
  obsEq_trans (obsEq_trans hs hw) (obsEq_symm ht)

/-- Counterexample: an empty target can refine anything. -/
theorem empty_refines {A : Type u} {B : Type v}
    (r : A → B → Prop) (s : Beh A) : Refines r s (fun _ => False) := by
  intro _ h
  exact False.elim h

theorem empty_has_no_behavior {A : Type u} :
    ¬ HasBehavior (fun (_ : A) => False) := by
  rintro ⟨_, h⟩
  exact h

/-- Two deterministic choices refine a common nondeterministic source. -/
theorem common_refinement_not_equivalence :
    Refines Eq (fun (_ : Bool) => True) (fun b => b = false) ∧
    Refines Eq (fun (_ : Bool) => True) (fun b => b = true) ∧
    ¬ ObsEq (fun (b : Bool) => b = false) (fun b => b = true) := by
  refine ⟨?_, ?_, ?_⟩
  · intro b _
    exact ⟨b, True.intro, rfl⟩
  · intro b _
    exact ⟨b, True.intro, rfl⟩
  · intro h
    have bad : false = true := (h false).mp rfl
    cases bad

#print axioms refines_comp
#print axioms refines_property
#print axioms witness_equivalence
#print axioms common_refinement_not_equivalence

end ProofScript.Theory
