import TrustLean.MicroC.UnsignedEval
import TrustLean.MicroC.Parser
open TrustLean

-- Model adapter, not automatic Lean extraction or a verified cross-system bridge.
def a : MicroCExpr := .varRef "x"
def b : MicroCExpr := .varRef "y"
def plus : MicroCExpr := .binOp .add a b
def minus : MicroCExpr := .binOp .sub a b
def lt : MicroCExpr := .binOp .ltOp a b
def twice : MicroCExpr := .binOp .add plus plus
def env (x y : Nat) : MicroCEnv := fun s =>
  if s == "x" then .int (Int.ofNat x) else .int (Int.ofNat y)
def runWord (e : MicroCExpr) (x y : Nat) : IO Nat := do
  match evalMicroCExpr_uint32 (env x y) e with
  | some (.int n) => return n.toNat
  | _ => throw (IO.userError "not word")
def runBelow (x y : Nat) : IO Bool := do
  match evalMicroCExpr_uint32 (env x y) lt with
  | some (.bool v) => return v
  | _ => throw (IO.userError "not bool")
def main : IO Unit := do
  for e in [plus,minus,lt,twice] do
    let text := microCExprToString e
    unless parseMicroCExpr text == some e do throw (IO.userError "roundtrip")
    IO.println s!"MICROC_TEXT {text}"
  for x in [0,1,2,2147483647,2147483648,4294967294,4294967295] do
    for y in [0,1,2,2147483647,2147483648,4294967294,4294967295] do
      let p ← runWord plus x y
      let m ← runWord minus x y
      let l ← runBelow x y
      let t ← runWord twice x y
      -- host-side conditional selection, NOT a MicroC statement proof.
      IO.println s!"RESULT {x} {y} {p} {m} {if l then 1 else 0} {if l then x else m} {t}"
-- Only inspect available primitive model equations, not failed agreement module.
#print axioms evalMicroCBinOp_uint32_add
#print axioms evalMicroCBinOp_uint32_sub
