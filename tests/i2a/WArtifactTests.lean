import ProofScript.Shared.WArtifact
import ProofScript.Admission

namespace I2aWArtifactTests
open ProofScript.Core ProofScript.Shared

def calcTerm : Term [.bool,.word,.word] .word :=
  .bind (.branch (.var .here)
    (.sub (.var (.there .here)) (.var (.there (.there .here))))
    (.add (.var (.there .here)) (.var (.there (.there .here)))))
    (.add (.var .here) (.word 7))

def unitCalc : Term [.word] .unit :=
  .bind (.add (.var .here) (.word 1)) .unit

def doubling : Nat → Term [.word] .word
  | 0 => .var .here
  | n+1 => .bind (doubling n) (.add (.var .here) (.var .here))

def branches : Nat → Term [.bool,.word] .word
  | 0 => .var (.there .here)
  | n+1 => .add (.branch (.var .here) (.word 1) (.word 2)) (branches n)

def write (name : String) (e : Term Γ t) : IO Unit := do
  unless preflight e do throw (IO.userError "I2A_WASM_REFUSED")
  let bytes := WArtifact.bytes e
  unless WArtifact.checkBytes e bytes && !(WArtifact.checkBytes e (bytes ++ [0])) do
    throw (IO.userError "I2A_WASM_CHECK_FAILED")
  IO.FS.writeBinFile ("i2a-evidence/" ++ name ++ ".wasm")
    (ByteArray.mk (bytes.toArray.map UInt8.ofNat))
  IO.println s!"I2A_WASM_ARTIFACT {name} bytes={bytes.length} locals={WLocal.scratch e}"

def runTests : IO Unit := do
  IO.FS.createDirAll "i2a-evidence"
  write "calc" calcTerm
  write "unit" unitCalc
  for n in [10,20,50,100] do
    write ("double" ++ toString n) (doubling n)
    write ("branch" ++ toString n) (branches n)
  IO.println "I2A_WASM_ARTIFACT_FIXTURES_PASS"

open Lean Meta Elab Command in
run_cmd liftTermElabM do
  let mut count : Nat := 0
  for (n, _) in (← getEnv).constants.toList do
    if (`ProofScript.Shared).isPrefixOf n || n.toString.startsWith "_private.ProofScript.Shared." then
      ProofScript.Admission.audit n
      count := count + 1
  unless count > 0 do throwError "empty I2a Wasm artifact audit"
  logInfo m!"I2A_WASM_ARTIFACT_AUDIT_PASS {count}"

end I2aWArtifactTests

-- lean --run expects a root-level main.
def main : IO Unit := I2aWArtifactTests.runTests
