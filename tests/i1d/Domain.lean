import I1dRules
import ProofScript.Admission

/-! Independently stated policies over logical propositions and unbounded Nat.
Proofs refer to exact named source definitions, not target/Core behavior. -/
namespace I1dDomain
open I1dRules
open ProofScript.Core (Word sub_mod word_range)
def PermissionSpec (authenticated blocked admin : Bool) (actor owner : BitVec 32) : Prop :=
  authenticated = true ∧ blocked = false ∧ (admin = true ∨ actor = owner)

def ReserveSpec (stock capacity quantity : Nat) : Nat :=
  if stock ≤ capacity ∧ quantity ≤ stock then stock - quantity else stock

def EligibilitySpec (member blocked : Bool) (decile quantity quota : Nat) : Prop :=
  member = true ∧ blocked = false ∧ 1 ≤ decile ∧ decile ≤ 4 ∧ 0 < quantity ∧ quantity ≤ quota

theorem permission_iff (authenticated blocked admin : Bool) (actor owner : BitVec 32) :
    permission authenticated blocked admin actor owner = true ↔
      PermissionSpec authenticated blocked admin actor owner := by
  cases authenticated <;> cases blocked <;> cases admin <;>
    simp [permission, PermissionSpec]

theorem permission_denied (a b admin : Bool) (actor owner : BitVec 32)
    (h : a = false ∨ b = true) : permission a b admin actor owner = false := by
  rcases h with h | h
  · simp [permission, h]
  · cases a <;> simp [permission, h]

theorem permission_owner (a b : Bool) (actor owner : BitVec 32)
    (h : permission a b false actor owner = true) : actor = owner := by
  have hs := (permission_iff a b false actor owner).mp h
  change a = true ∧ b = false ∧ (false = true ∨ actor = owner) at hs
  simpa using hs.2.2

theorem sub_without_wrap (x y : BitVec 32) (h : y.toNat ≤ x.toNat) :
    (x-y).toNat = x.toNat-y.toNat := by
  have hr := word_range x
  have hlt : x.toNat - y.toNat < 2^32 := by omega
  have he : 2^32+x.toNat-y.toNat = (x.toNat-y.toNat)+2^32 := by omega
  rw [sub_mod, he, Nat.add_mod]
  simp [Nat.mod_eq_of_lt hlt]

theorem reserve_exact (s c q : BitVec 32) :
    (reserve s c q).toNat = ReserveSpec s.toNat c.toNat q.toNat := by
  by_cases hc : c.toNat < s.toNat
  · have hn : ¬s.toNat ≤ c.toNat := by omega
    simp [reserve, below, ReserveSpec, hc, hn]
  · have hv : s.toNat ≤ c.toNat := by omega
    by_cases hq : s.toNat < q.toNat
    · have hn : ¬q.toNat ≤ s.toNat := by omega
      simp [reserve, below, ReserveSpec, hc, hq, hv, hn]
    · have hle : q.toNat ≤ s.toNat := by omega
      simp [reserve, below, ReserveSpec, hc, hq, hv, hle, sub_without_wrap s q hle]

theorem reserve_nonincrease (s c q : BitVec 32) :
    (reserve s c q).toNat ≤ s.toNat := by
  rw [reserve_exact]
  unfold ReserveSpec
  split <;> omega

theorem reserve_preserves_bound (s c q : BitVec 32) (h : s.toNat ≤ c.toNat) :
    (reserve s c q).toNat ≤ c.toNat :=
  Nat.le_trans (reserve_nonincrease s c q) h

theorem reserve_refused (s c q : BitVec 32)
    (h : c.toNat < s.toNat ∨ s.toNat < q.toNat) :
    (reserve s c q).toNat = s.toNat := by
  have hn : ¬(s.toNat ≤ c.toNat ∧ q.toNat ≤ s.toNat) := by omega
  rw [reserve_exact]
  simp [ReserveSpec, hn]

theorem reserve_movement_iff (s c q : BitVec 32) :
    (reserve s c q).toNat < s.toNat ↔
      s.toNat ≤ c.toNat ∧ 0 < q.toNat ∧ q.toNat ≤ s.toNat := by
  rw [reserve_exact]
  unfold ReserveSpec
  by_cases h : s.toNat ≤ c.toNat ∧ q.toNat ≤ s.toNat
  · simp only [if_pos h]
    omega
  · simp only [if_neg h]
    omega

theorem eligibility_iff (member blocked : Bool) (d q quota : BitVec 32) :
    eligibility member blocked d q quota = true ↔
      EligibilitySpec member blocked d.toNat q.toNat quota.toNat := by
  by_cases h1 : d.toNat < 1 <;> by_cases h2 : 4 < d.toNat <;>
    by_cases h3 : q.toNat < 1 <;> by_cases h4 : quota.toNat < q.toNat <;>
    cases member <;> cases blocked <;>
    simp [eligibility, below, EligibilitySpec, h1, h2, h3, h4] <;> omega

theorem eligibility_bounds (member blocked : Bool) (d q quota : BitVec 32)
    (h : eligibility member blocked d q quota = true) :
    1 ≤ d.toNat ∧ d.toNat ≤ 4 ∧ 0 < q.toNat ∧ q.toNat ≤ quota.toNat :=
  ((eligibility_iff member blocked d q quota).mp h).2.2

-- Nonvacuity and boundary witnesses. These check actual named functions.
example : permission true false false 7 7 = true := by decide
example : permission true true true 7 7 = false := by decide
example : reserve 0 100 1 = 0 := by decide
example : reserve 4294967295 4294967295 4294967295 = 0 := by decide
example : reserve 11 10 1 = 11 := by decide
example : eligibility true false 4 1 1 = true := by decide
example : eligibility true false 5 1 1 = false := by decide
example : eligibility true false 1 0 1 = false := by decide

open Lean Meta Elab Command in
run_cmd liftTermElabM do
  for n in [``permission_iff,``permission_denied,``permission_owner,
    ``sub_without_wrap,``reserve_exact,``reserve_nonincrease,
    ``reserve_preserves_bound,``reserve_refused,``reserve_movement_iff,
    ``eligibility_iff,``eligibility_bounds] do
    ProofScript.Admission.audit n
    logInfo m!"I1D_DOMAIN_AUDIT {n}: {← collectAxioms n}"
  logInfo "I1D_DOMAIN_PASS 11 independent domain theorems"

end I1dDomain
