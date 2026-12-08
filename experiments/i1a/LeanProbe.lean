import Rules
def main : IO Unit := do
  for x in [0,1,2,2147483647,2147483648,4294967294,4294967295] do
    for y in [0,1,2,2147483647,2147483648,4294967294,4294967295] do
      let a : BitVec 32 := BitVec.ofNat 32 x
      let b : BitVec 32 := BitVec.ofNat 32 y
      IO.println s!"RESULT {x} {y} {(addWord a b).toNat} {(subWord a b).toNat} {if belowWord a b then 1 else 0} {(debitWord a b).toNat} {(shareWord a b).toNat}"
