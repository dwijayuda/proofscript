-- Independent matched workload, no ProofScript dependency.
-- No production admission is implemented here.
def addWord (x y : BitVec 32) : BitVec 32 := x + y
def subWord (x y : BitVec 32) : BitVec 32 := x - y
def belowWord (x y : BitVec 32) : Bool := decide (x.toNat < y.toNat)
def debitWord (x y : BitVec 32) : BitVec 32 :=
  if belowWord x y then x else subWord x y
def permitWord (enabled : Bool) (x y : BitVec 32) : Bool :=
  if enabled then belowWord x y else false
def shareWord (x y : BitVec 32) : BitVec 32 :=
  let z := addWord x y
  z + z
