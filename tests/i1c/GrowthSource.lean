import Lean
namespace GrowthSource
def tower (x : BitVec 32) : BitVec 32 :=
  let a := x+x
  let b := a+a
  let c := b+b
  let d := c+c
  let e := d+d
  let f := e+e
  f+f
end GrowthSource
