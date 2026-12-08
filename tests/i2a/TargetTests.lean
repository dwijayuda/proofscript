import ProofScript.Shared.CLocal
import ProofScript.Shared.JLocal
import ProofScript.Admission
open ProofScript.Core ProofScript.Shared

namespace I2aTargets

def join (b : Bool) (x y : Word) : Word :=
  if b then x - y else y + x

def joinTerm : Term [.bool,.word,.word] .word :=
  .bind (.branch (.var .here)
    (.sub (.var (.there .here)) (.var (.there (.there .here))))
    (.add (.var (.there (.there .here))) (.var (.there .here))))
    (.add (.var .here) (.word 7))

def nestedTerm : Term [.word] .word :=
  .bind (.add (.var .here) (.word 1))
    (.bind (.sub (.var .here) (.word 2))
      (.sub (.var (.there .here)) (.var .here)))

def boolTerm : Term [.word,.word] .bool :=
  .bnot (.branch (.ult (.var .here) (.var (.there .here)))
    (.eqWord (.var .here) (.var (.there .here))) (.boolean true))

def unitTerm : Term [.bool,.unit] .unit :=
  .branch (.var .here) (.var (.there .here)) .unit

example (env : Env [.bool,.word,.word]) :
    CLocal.execute (CLocal.program joinTerm) (ProofScript.Certified.cEnv env) =
      ProofScript.Certified.cEncode .word (eval joinTerm env) :=
  CLocal.program_correct joinTerm env
example (env : Env [.bool,.word,.word]) :
    JLocal.execute (JLocal.program joinTerm) (ProofScript.Certified.jEnv env) =
      ProofScript.Certified.jEncode .word (eval joinTerm env) :=
  JLocal.program_correct joinTerm env

open ProofScript.Certified in
def compare (e : Term Γ t) (env : Env Γ) : Bool :=
  match t with
  | .word => cDecode .word (CLocal.execute (CLocal.program e) (cEnv env)) == some (eval e env) &&
      jDecode .word (JLocal.execute (JLocal.program e) (jEnv env)) == some (eval e env)
  | .bool => cDecode .bool (CLocal.execute (CLocal.program e) (cEnv env)) == some (eval e env) &&
      jDecode .bool (JLocal.execute (JLocal.program e) (jEnv env)) == some (eval e env)
  | .unit => cDecode .unit (CLocal.execute (CLocal.program e) (cEnv env)) == some () &&
      jDecode .unit (JLocal.execute (JLocal.program e) (jEnv env)) == some ()

open Lean Meta Elab Command in
run_cmd liftTermElabM do
  let mut count : Nat := 0
  for (n, _) in (← getEnv).constants.toList do
    if (`ProofScript.Shared).isPrefixOf n || n.toString.startsWith "_private.ProofScript.Shared." then
      ProofScript.Admission.audit n
      count := count + 1
  unless count > 0 do throwError "empty I2a target audit"
  for n in [``CLocal.program_correct,``CLocal.program_all_runs,``CLocal.program_defined,
      ``CLocal.program_decoded,``JLocal.program_correct,``JLocal.program_all_runs,
      ``JLocal.program_defined,``JLocal.program_decoded] do
    logInfo m!"I2A_TARGET_AUDIT {n}: {← collectAxioms n}"
  logInfo m!"I2A_TARGET_NAMESPACE_AUDIT_PASS {count}"

def runTests : IO Unit := do
  let edges : List Word := [0,1,2,3,2147483647,2147483648,4294967294,4294967295]
  let mut count : Nat := 0
  for x in edges do
    unless compare nestedTerm (.cons x .nil) do throw (IO.userError "nested mismatch")
    count := count + 1
    for y in edges do
      unless compare boolTerm (.cons x (.cons y .nil)) do throw (IO.userError "bool mismatch")
      count := count + 1
      for b in [false,true] do
        unless compare joinTerm (.cons b (.cons x (.cons y .nil))) do
          throw (IO.userError "join mismatch")
        count := count + 1
  for b in [false,true] do
    unless compare unitTerm (.cons b (.cons () .nil)) do throw (IO.userError "unit mismatch")
    count := count + 1
  IO.println s!"I2A_TARGET_MODEL_PASS {count} observations per textual target; no native execution"

end I2aTargets

-- lean --run expects a root-level main.
def main : IO Unit := I2aTargets.runTests
