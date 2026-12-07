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


/-! T1: elementary relational algebra. All equivalences are pointwise. -/

universe z

def WP {A : Type u} {B : Type v}
    (r : A → B → Prop) (q : Beh B) : Beh A :=
  fun a => ∀ b, r a b → q b

theorem refines_iff_image {A : Type u} {B : Type v}
    (r : A → B → Prop) (s : Beh A) (t : Beh B) :
    Refines r s t ↔ Satisfies t (Image r s) := Iff.rfl

theorem relComp_left_id {A : Type u} {B : Type v}
    (r : A → B → Prop) (a : A) (b : B) :
    RelComp Eq r a b ↔ r a b := by
  constructor
  · intro h
    obtain ⟨a', he, hr⟩ := h
    cases he
    exact hr
  · intro h
    exact ⟨a, rfl, h⟩

theorem relComp_right_id {A : Type u} {B : Type v}
    (r : A → B → Prop) (a : A) (b : B) :
    RelComp r Eq a b ↔ r a b := by
  constructor
  · intro h
    obtain ⟨b', hr, he⟩ := h
    cases he
    exact hr
  · intro h
    exact ⟨b, h, rfl⟩

theorem relComp_assoc {A : Type u} {B : Type v} {C : Type w} {D : Type z}
    (r : A → B → Prop) (q : B → C → Prop) (p : C → D → Prop)
    (a : A) (d : D) :
    RelComp (RelComp r q) p a d ↔ RelComp r (RelComp q p) a d := by
  constructor
  · intro h
    obtain ⟨c, ⟨b, hab, hbc⟩, hcd⟩ := h
    exact ⟨b, hab, ⟨c, hbc, hcd⟩⟩
  · intro h
    obtain ⟨b, hab, ⟨c, hbc, hcd⟩⟩ := h
    exact ⟨c, ⟨b, hab, hbc⟩, hcd⟩

theorem image_monotone {A : Type u} {B : Type v}
    (r : A → B → Prop) {s t : Beh A}
    (h : Satisfies s t) : Satisfies (Image r s) (Image r t) := by
  intro b hb
  obtain ⟨a, ha, hr⟩ := hb
  exact ⟨a, h a ha, hr⟩

theorem image_wp_adjunction {A : Type u} {B : Type v}
    (r : A → B → Prop) (s : Beh A) (q : Beh B) :
    Satisfies (Image r s) q ↔ Satisfies s (WP r q) := by
  constructor
  · intro h a ha b hr
    exact h b ⟨a, ha, hr⟩
  · intro h b hb
    obtain ⟨a, ha, hr⟩ := hb
    exact h a ha b hr

/-- N1: even a nonempty source does not imply nonempty target. -/
theorem nonempty_source_empty_target :
    HasBehavior (fun n : Nat => n = 0) ∧
    Refines Eq (fun n : Nat => n = 0) (fun (_ : Nat) => False) ∧
    ¬ HasBehavior (fun (_ : Nat) => False) := by
  exact ⟨⟨0, rfl⟩, empty_refines Eq _, empty_has_no_behavior⟩

/-- N3: relation composition does not assume fixed-relation transitivity. -/
def stepRelation (a b : Nat) : Prop := b = a + 1

theorem fixed_relation_not_transitive :
    RelComp stepRelation stepRelation 0 2 ∧ ¬ stepRelation 0 2 := by
  constructor
  · exact ⟨1, rfl, rfl⟩
  · intro h
    have he : (2 : Nat) = 1 := h
    cases he

end ProofScript.Theory
