import ProofScript.Theory.Certified

open ProofScript
open ProofScript.Certified

-- The actual compiler output ASTs, evaluated independently by the three
-- approved target interpreters. This test executable is not proof evidence.
def results (e : Core.Term Γ t) (env : Core.Env Γ) :
    Option (Core.Val t) × Option (Core.Val t) × Option (Core.Val t) :=
  (cDecode t (C11.execute (cProgram e) (cEnv env)),
   jDecode t (ES2025.execute (jProgram e) (jEnv env)),
   wDecode t (Wasm1.exec (wProgram e) (wEnv env,.nil)).2)

def collect (e : Core.Term Γ t) (env : Core.Env Γ) (toNat : Core.Val t → Nat) :
    IO (List Nat) := do
  match results e env with
  | (some c,some j,some w) => return [toNat c,toNat j,toNat w]
  | _ => throw (IO.userError "Target decoder rejected generated AST result")

-- Nested conditional inside a binary operand, Unit binding and shadowing.
def nested : Core.Term [.word,.word] .word :=
  .add
    (.bind .unit
      (.branch
        (.bnot (.eqWord (.var (.there .here)) (.var (.there (.there .here)))))
        (.sub (.var (.there .here)) (.var (.there (.there .here))))
        (.word 7)))
    (.bind (.word 2) (.add (.var .here) (.var (.there .here))))

def unitTerm : Core.Term [.word,.word] .unit :=
  .branch (.ult (.var .here) (.var (.there .here)))
    (.bind (.add (.var .here) (.word 1)) .unit)
    .unit

def unitInput : Core.Term [.unit,.word,.word] .unit := .var .here

def row (a b : Nat) : IO (List Nat) := do
  let x : Core.Word := BitVec.ofNat 32 a
  let y : Core.Word := BitVec.ofNat 32 b
  let env := Core.env2 x y
  let p ← collect Core.incCore (Core.env1 x) BitVec.toNat
  let q ← collect Core.updateCore env BitVec.toNat
  let r ← collect Core.belowCore env Bool.toNat
  let s ← collect Core.allowedCore (Core.env3 true x y) Bool.toNat
  let u ← collect Core.allowedCore (Core.env3 false x y) Bool.toNat
  let v ← collect nested env BitVec.toNat
  let w ← collect unitTerm env (fun _ => 0)
  let z ← collect unitInput (.cons () env) (fun _ => 0)
  return p ++ q ++ r ++ s ++ u ++ v ++ w ++ z

def main : IO Unit := do
  let stdin ← IO.getStdin
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    match line.trimAscii.toString.splitOn " " with
    | [a,b] =>
      match a.toNat?, b.toNat? with
      | some x,some y =>
        let vals ← row x y
        IO.println (String.intercalate " " (vals.map toString))
      | _,_ => throw (IO.userError "Invalid input")
    | _ => throw (IO.userError "Invalid pair")
