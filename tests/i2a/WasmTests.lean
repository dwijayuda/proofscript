
import ProofScript.Shared.WLocal
import ProofScript.Admission
open ProofScript.Core ProofScript.Shared ProofScript.Wasm1

namespace I2aWasmTests

def fixture : Term [.word,.word] .word :=
  .bind (.sub (.var .here) (.var (.there .here)))
    (.branch (.ult (.var .here) (.var (.there .here)))
      (.add (.var .here) (.word 7)) (.var (.there .here)))

def slots : WLocal.Slots [.word,.word] 64 := fun v =>
  match v with
  | .here => 0
  | .there .here => 1

def frame (x y : Word) : Locals 64 :=
  fun i => if i.val = 0 then encodeWord x else if i.val = 1 then encodeWord y else bits 4294967295

def code : Code 64 0 1 :=
  WLocal.lower (compile fixture) slots 2 (by decide)

def runTests : IO Unit := do
  let edges : List Word := [0,1,2,2147483647,2147483648,4294967294,4294967295]
  let mut count : Nat := 0
  for x in edges do
    for y in edges do
      let r := exec code (frame x y,.nil)
      unless (top r.2).val == (eval fixture (.cons x (.cons y .nil))).toNat &&
          r.1 0 == encodeWord x && r.1 1 == encodeWord y do
        throw (IO.userError "I2A_WASM_MODEL_MISMATCH")
      count := count + 1
  IO.println s!"I2A_WASM_MODEL_PASS {count} observations; arbitrary nonzero scratch; no native execution"

open Lean Meta Elab Command in
run_cmd liftTermElabM do
  let mut count : Nat := 0
  for (n, _) in (← getEnv).constants.toList do
    if (`ProofScript.Shared).isPrefixOf n || n.toString.startsWith "_private.ProofScript.Shared." then
      ProofScript.Admission.audit n
      count := count + 1
  unless count > 0 do throwError "empty I2a Wasm audit"
  logInfo m!"I2A_WASM_AUDIT {← collectAxioms ``WLocal.lower_correct}"
  logInfo m!"I2A_WASM_NAMESPACE_AUDIT_PASS {count}"

end I2aWasmTests

-- lean --run expects a root-level main.
def main : IO Unit := I2aWasmTests.runTests
