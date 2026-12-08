import Std.WP
import Std.Tactic.Do
open Std.WP Lean.Order
set_option experimental.vcgen true

-- Forward-looking proof experiment only; StateM outside PS-Scalar-0.1.
def reserve (amount : Nat) : StateM Nat Bool := do
  let stock ← get
  if amount ≤ stock then
    set (stock - amount)
    return true
  else
    return false

theorem reserve_spec (amount initial : Nat) :
    ⦃fun stock => stock = initial⦄ reserve amount
      ⦃fun ok stock => stock ≤ initial ∧
        (ok = true ↔ amount ≤ initial) ∧
        (if ok then stock = initial - amount else stock = initial)⦄ := by
  vcgen [reserve] with finish

#print axioms reserve_spec
