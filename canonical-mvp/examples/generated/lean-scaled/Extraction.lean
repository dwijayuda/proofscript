import Canonical.Certified

def scaled (x y : UInt32) : UInt32 :=
  let value := x * 17
  UInt32.add value y

#proofscript_extract scaled as extractedCorrect

def extractedIR : Canonical.Expr := .add (.mul .x (.lit 17)) .y

theorem checkedExecution (x y : UInt32) :
    Canonical.WasmSpec.ExecutesBytes (Canonical.wasmBytes extractedIR)
      x.toBitVec y.toBitVec (scaled x y).toBitVec :=
  Canonical.WasmSpec.extracted_definition_executes scaled extractedIR
    extractedCorrect x y (by simp [extractedIR, Canonical.validLiterals, Canonical.modulus])
    (by simp [extractedIR, Canonical.functionBody, Canonical.compile, Canonical.encodeCode,
      Canonical.encodeInstr, Canonical.sleb32, Canonical.modulus])
    (by simp [extractedIR, Canonical.codePayload, Canonical.functionBody, Canonical.compile,
      Canonical.encodeCode, Canonical.encodeInstr, Canonical.sleb32, Canonical.modulus,
      Canonical.unsigned, Canonical.uleb])

#print axioms extractedCorrect
#check extractedCorrect
#print axioms checkedExecution
#check checkedExecution
#proofscript_wasm scaled as directExecution to "direct.wasm"
#print axioms directExecution
#check directExecution
