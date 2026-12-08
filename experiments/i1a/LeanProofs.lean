import Std.Tactic
import Rules

theorem debit_safe (x y : BitVec 32) : (debitWord x y).toNat ≤ x.toNat := by
  unfold debitWord belowWord subWord
  split <;> rename_i h
  · exact Nat.le_refl _
  · simp only [decide_eq_true_eq, not_lt] at h
    rw [BitVec.toNat_sub]
    have hx := x.isLt
    have hy := y.isLt
    omega

theorem debit_denied (x y : BitVec 32) (h : x.toNat < y.toNat) :
    debitWord x y = x := by simp [debitWord,belowWord,h]

theorem permit_disabled (x y : BitVec 32) : permitWord false x y = false := rfl

theorem share_correct (x y : BitVec 32) : shareWord x y = (x+y)+(x+y) := rfl

#print axioms debit_safe
#print axioms debit_denied
#print axioms permit_disabled
#print axioms share_correct
