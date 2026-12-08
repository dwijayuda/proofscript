import Lean

/-! Pure scalar decision functions. All policy specifications and proofs are in
a separate module, and are not imported by these executable definitions. -/
namespace I1dRules

def below (x y : BitVec 32) : Bool := decide (x.toNat < y.toNat)

def permission (authenticated blocked admin : Bool) (actor owner : BitVec 32) : Bool :=
  if authenticated then
    if blocked then false
    else if admin then true else decide (actor = owner)
  else false

def reserve (stock capacity quantity : BitVec 32) : BitVec 32 :=
  if below capacity stock then stock
  else if below stock quantity then stock
  else stock - quantity

def eligibility (member blocked : Bool) (decile quantity quota : BitVec 32) : Bool :=
  if member then
    if blocked then false
    else if below decile 1 then false
    else if below 4 decile then false
    else if below quantity 1 then false
    else !below quota quantity
  else false

end I1dRules
