import Lean
namespace I1bSources
def zero : BitVec 32 := 0
def high : BitVec 32 := 4294967295
def truth : Bool := true
def falsehood : Bool := false
def done : Unit := ()
def identity (x : BitVec 32) : BitVec 32 := x
def subtract (x y : BitVec 32) : BitVec 32 := x - y
def add (x y : BitVec 32) : BitVec 32 := x + y
def negate (x : Bool) : Bool := !x
def equal (x y : BitVec 32) : Bool := decide (x = y)
def below (x y : BitVec 32) : Bool := decide (x.toNat < y.toNat)
def select (b : Bool) (x y : BitVec 32) : BitVec 32 := if b then x else y
def nested (x y : BitVec 32) : BitVec 32 :=
  let x := x - y
  let y := y + 7
  x - y
def helper (x y : BitVec 32) : BitVec 32 := x - y
def viaHelper (x y : BitVec 32) : BitVec 32 := helper y x + 3
def mixed (_u : Unit) (b : Bool) (x y : BitVec 32) : BitVec 32 :=
  if !b then x - y else y - x
def unitInput (_ : Unit) : Unit := ()
def badNat (x : Nat) : Nat := x
def badInt (x : Int) : Int := x
def badMul (x y : BitVec 32) : BitVec 32 := x*y
def badDiv (x y : BitVec 32) : BitVec 32 := x/y
def badHigher (f : BitVec 32 → BitVec 32) (x : BitVec 32) := f x
def badPair (x : BitVec 32 × BitVec 32) := x.1
def badLoop (x : BitVec 32) : BitVec 32 := List.foldl (· + ·) x [1,2]
def badProp (x : BitVec 32) (_h : x = 0) := x
axiom untrustedWord : BitVec 32
noncomputable def badAxiom : BitVec 32 := untrustedWord
opaque hidden : BitVec 32 := 7
def badOpaque : BitVec 32 := hidden
unsafe def badUnsafe (x : BitVec 32) := x
@[extern "never_called_i1b"] def badExtern (x : BitVec 32) := x
def badPoly {α : Type} (x : α) := x
def badLarge : BitVec 32 := 4294967296
def badDead (x y : BitVec 32) : BitVec 32 := let _z := x*y; x
def badRec (n : Nat) (x : BitVec 32) : BitVec 32 :=
  match n with | 0 => x | k+1 => badRec k (x+1)
-- A definitionally equal custom instance must still be refused.
def customAdd : HAdd (BitVec 32) (BitVec 32) (BitVec 32) := ⟨fun a b => a+b⟩
def badInstance (a b : BitVec 32) : BitVec 32 :=
  @HAdd.hAdd _ _ _ customAdd a b
def badExternHelper (x : BitVec 32) : BitVec 32 := badExtern x
noncomputable def badProof : BitVec 32 := by
  exact untrustedWord
def badTypeAlias := BitVec 32
def badAlias (x : badTypeAlias) : BitVec 32 := x
def ignore (x _y : BitVec 32) := x
def badIgnored (x y : BitVec 32) := ignore x (x*y)
def alternative (x : BitVec 32) := x+1
@[implemented_by alternative] def badImplementation (x : BitVec 32) := x
def explosion0 (x : BitVec 32) := x
def explosion1 (x : BitVec 32) := explosion0 x + explosion0 x
def explosion2 (x : BitVec 32) := explosion1 x + explosion1 x
def explosion3 (x : BitVec 32) := explosion2 x + explosion2 x
def explosion4 (x : BitVec 32) := explosion3 x + explosion3 x
def explosion5 (x : BitVec 32) := explosion4 x + explosion4 x
def explosion6 (x : BitVec 32) := explosion5 x + explosion5 x
def explosion7 (x : BitVec 32) := explosion6 x + explosion6 x
def explosion8 (x : BitVec 32) := explosion7 x + explosion7 x
def explosion9 (x : BitVec 32) := explosion8 x + explosion8 x
end I1bSources

open Lean Elab Command in
run_cmd do
  for (n,info) in (← getEnv).constants.toList do
    if (`I1bSources).isPrefixOf n then
      logInfo m!"I1B_DIRECT {n}: {info.type.getUsedConstants ++ (info.value?.map (·.getUsedConstants)).getD #[]}"
