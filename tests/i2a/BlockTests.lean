import Lean
import ProofScript.Shared.Block
import ProofScript.Admission
open ProofScript.Core
open ProofScript.Shared

def tower : Nat → Term [] .word
  | 0 => .word 1
  | n+1 => .bind (tower n) (.add (.var .here) (.var .here))

def branchTower : Nat → Term [] .word
  | 0 => .word 0
  | n+1 => .add (.branch (.boolean true) (.word 1) (.word 2)) (branchTower n)

def shadow : Term [.word] .word :=
  .bind (.add (.var .here) (.word 1))
    (.bind (.sub (.var .here) (.word 2))
      (.sub (.var (.there .here)) (.var .here)))

def unitCase : Term [.unit,.bool] .unit :=
  .bind (.var .here) (.branch (.var (.there (.there .here))) (.var .here) .unit)

def boolCase : Term [.word,.word] .bool :=
  .bnot (.branch (.ult (.var .here) (.var (.there .here)))
    (.eqWord (.var .here) (.var (.there .here))) (.boolean true))

example (env : Env [.word]) : run (compile shadow) env = eval shadow env :=
  compile_correct shadow env
example : run (compile shadow) (.cons 4294967295 .nil) = 2 := by decide
example : run (compile boolCase) (.cons 0 (.cons 1 .nil)) = true := by decide
example : run (compile unitCase) (.cons () (.cons false .nil)) = () := by decide
example : ¬ Runs (.cons 7 (.cons 3 .nil))
    (compile (.sub (.var .here) (.var (.there .here)) : Term [.word,.word] .word)) 4294967292 := by
  rw [compile_all_runs]
  decide

-- A typed variable cannot be forged at an empty environment.
example (v : Var [] .word) : False := by cases v

open Lean Meta Elab Command in
run_cmd liftTermElabM do
  let mut count : Nat := 0
  for (n, _) in (← getEnv).constants.toList do
    if (`ProofScript.Shared).isPrefixOf n || n.toString.startsWith "_private.ProofScript.Shared." then
      ProofScript.Admission.audit n
      count := count + 1
  unless count > 0 do throwError "empty I2a axiom audit"
  for n in [``runs_sound,``runs_complete,``compile_correct,``compile_all_runs,
      ``compile_defined,``compile_nodes,``compile_binds,``preflight_bounds] do
    logInfo m!"I2A_AUDIT {n}: {← collectAxioms n}"
  logInfo m!"I2A_NAMESPACE_AUDIT_PASS {count}"

def main : IO Unit := do
  for n in [10,20,50,100] do
    for (family,e) in [("let",tower n),("branch",branchTower n)] do
      if preflight e then
        let b := compile e
        unless nodes b <= 5 * sourceNodes e && binds b + 1 <= 1024 &&
            run b .nil == eval e .nil do
          throw (IO.userError "I2A_IR_MISMATCH")
        IO.println s!"I2A_IR_GROWTH {family} {n} source={sourceNodes e} nodes={nodes b} binds={binds b}"
      else
        if n <= 50 then throw (IO.userError "I2A_DEPTH50_REFUSED")
        IO.println s!"I2A_IR_REFUSED {family} {n}"
  for e in [tower 300,branchTower 300] do
    if preflight e then throw (IO.userError "I2A_UNBOUNDED_GROWTH")
  IO.println "I2A_IR_FIXTURES_PASS"
