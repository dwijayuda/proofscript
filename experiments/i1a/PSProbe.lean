import ProofScript
import Rules
import LeanProofs

open ProofScript Core Artifact

def xVar : Term [.word,.word] .word := .var .here
def yVar : Term [.word,.word] .word := .var (.there .here)
def addT : Term [.word,.word] .word := .add xVar yVar
def subT : Term [.word,.word] .word := .sub xVar yVar
def belowT : Term [.word,.word] .bool := .ult xVar yVar
def debitT : Term [.word,.word] .word := .branch belowT xVar subT
def shareT : Term [.word,.word] .word := .bind addT (.add (.var .here) (.var .here))

-- Manual correspondence, not production automatic admission.
theorem add_match (x y : Word) : eval addT (env2 x y) = addWord x y := rfl
theorem sub_match (x y : Word) : eval subT (env2 x y) = subWord x y := rfl
theorem below_match (x y : Word) : eval belowT (env2 x y) = belowWord x y := rfl
theorem debit_match (x y : Word) : eval debitT (env2 x y) = debitWord x y := rfl
theorem share_match (x y : Word) : eval shareT (env2 x y) = shareWord x y := rfl

theorem debit_target_property (target : Target) (x y : Word)
    (o : Theory.Outcome Word) :
    targetNorm target debitT (env2 x y) o →
      ∃ z, o = .returned z ∧ z.toNat ≤ x.toNat := by
  intro h
  have he := (target_norm_iff target debitT (env2 x y) o).mp h
  rw [debit_match] at he
  exact ⟨debitWord x y,he,debit_safe x y⟩

#print axioms debit_target_property

def writeOne (out : System.FilePath) (name : String) (e : Term [.word,.word] t) : IO Unit := do
  for target in [Target.c, .js, .wasm] do
    let bs := artifact target e
    unless checkBytes target e bs do throw (IO.userError "canonical bytes check failed")
    unless bs.all (· < 256) do throw (IO.userError "non-byte")
    let ext := match target with
      | .c => "c" | .js => "mjs" | .wasm => "wasm"
    IO.FS.writeBinFile (out / (name ++ "." ++ ext)) ⟨(bs.map UInt8.ofNat).toArray⟩
    IO.println s!"PS_ARTIFACT {name} {ext} {bs.length}"

def main (args : List String) : IO Unit := do
  let [dir] := args | throw (IO.userError "output dir required")
  let out := System.FilePath.mk dir
  IO.FS.createDirAll out
  writeOne out "add" addT
  writeOne out "sub" subT
  writeOne out "below" belowT
  writeOne out "debit" debitT
  writeOne out "share" shareT
  for x in [0,1,2,2147483647,2147483648,4294967294,4294967295] do
    for y in [0,1,2,2147483647,2147483648,4294967294,4294967295] do
      let env := env2 (BitVec.ofNat 32 x) (BitVec.ofNat 32 y)
      IO.println s!"RESULT {x} {y} {(eval addT env).toNat} {(eval subT env).toNat} {if eval belowT env then 1 else 0} {(eval debitT env).toNat} {(eval shareT env).toNat}"
