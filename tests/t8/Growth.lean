import ProofScript.Theory.Closeout
open ProofScript
open ProofScript.Artifact

-- Source constructor count is 1 + 4*n; canonical substitution duplicates
-- the previous term. This is a measurement, not a performance theorem.
def tower : Nat → Core.Term [] .word
  | 0 => .word 1
  | n+1 => .bind (tower n) (.add (.var .here) (.var .here))

def main : IO Unit := do
  for n in [0,2,4,6,8,10,12] do
    let e := tower n
    let c := (artifact .c e).length
    let j := (artifact .js e).length
    let w := (artifact .wasm e).length
    let result := Core.eval e .nil
    unless result.toNat == 2^n do throw (IO.userError "growth fixture changed")
    IO.println s!"T8_GROWTH {n} {1+4*n} {c} {j} {w}"
