import Canonical.WasmSpec

namespace Canonical.Certified

theorem encoding_appends (first second : List Instr) :
    encodeCode (first ++ second) = encodeCode first ++ encodeCode second := by
  induction first with
  | nil => simp [encodeCode]
  | cons i rest ih => simp [encodeCode_cons, ih, List.append_assoc]

theorem code_length (e : Expr) : (encodeCode (compile e)).length ≤ 6 * Scope.nodes e := by
  induction e with
  | x | y | lit _ | bool _ =>
    simp [compile, encodeCode_cons, encodeCode.eq_1, Scope.nodes, encodeInstr, sleb32]
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    simp [compile, encoding_appends, encodeCode_cons, encodeCode.eq_1, Scope.nodes, encodeInstr]
    omega
  | ite c a b ic ia ib =>
    simp [compile, encoding_appends, encodeCode_cons, encodeCode.eq_1, Scope.nodes, encodeInstr]
    omega

theorem length_uleb (n fuel : Nat) : (uleb fuel n).length ≤ fuel := by
  induction fuel generalizing n with
  | zero => simp [uleb]
  | succ f ih =>
    unfold uleb
    split
    · simp
    · simp only [List.length_cons]
      exact Nat.succ_le_succ (ih _)

theorem framing_lengths (e : Expr) (h : Scope.nodes e ≤ 512) :
    (functionBody e).length < modulus ∧ (codePayload e).length < modulus := by
  have code := code_length e
  have body : (functionBody e).length = (encodeCode (compile e)).length + 2 := by
    simp [functionBody]
  have head : (unsigned (functionBody e).length).length ≤ 5 := length_uleb _ _
  have all : (codePayload e).length = (unsigned (functionBody e).length).length +
      (functionBody e).length + 1 := by simp [codePayload]
  unfold modulus
  omega

theorem checked_extraction_executes (f : UInt32 → UInt32 → UInt32) (e : Expr)
    (certificate : f = Extract.wordModel e) (typecheck : infer e = some .word)
    (size : Scope.nodes e ≤ 512) (x y : UInt32) :
    WasmSpec.ExecutesBytes (wasmBytes e) x.toBitVec y.toBitVec (f x y).toBitVec :=
  WasmSpec.extracted_definition_executes f e certificate x y (inferred_literals_valid e .word typecheck)
    (framing_lengths e size).1 (framing_lengths e size).2

theorem checked_extraction_result (f : UInt32 → UInt32 → UInt32) (e : Expr)
    (certificate : f = Extract.wordModel e) (typecheck : infer e = some .word)
    (size : Scope.nodes e ≤ 512) (x y : UInt32) (result : WasmSpec.Word)
    (execution : WasmSpec.ExecutesBytes (wasmBytes e) x.toBitVec y.toBitVec result) :
    result.toNat = (f x y).toNat :=
  WasmSpec.extracted_definition_result f e certificate x y result
    (inferred_literals_valid e .word typecheck) (framing_lengths e size).1 (framing_lengths e size).2
    execution

open Lean Elab Command

elab "#proofscript_wasm " source:ident " as " proof:ident " to " output:str : command => do
  let fn ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo source
  let namespaceName ← getCurrNamespace
  let witnessName := Name.str proof.getId "wordModel"
  let ir ← Extract.certify source witnessName
  let proofName := namespaceName ++ proof.getId
  let certificate ← liftTermElabM do
    let quoted := Extract.quoteIR ir
    let inferred := mkApp (mkConst ``infer) quoted
    let expected ← Meta.mkAppM ``Option.some #[mkConst ``Ty.word]
    let typecheck ← Meta.mkDecideProof (← Meta.mkEq inferred expected)
    let codeSize := mkApp (mkConst ``Scope.nodes) quoted
    let bounded ← Meta.mkDecideProof (← Meta.mkAppM ``LE.le #[codeSize, mkNatLit 512])
    let value ← Meta.mkAppM ``checked_extraction_executes
      #[mkConst fn, quoted, mkConst (namespaceName ++ witnessName), typecheck, bounded]
    let type ← Meta.inferType value
    return {name := proofName, levelParams := [], type, value}
  liftCoreM <| withOptions (fun o => Lean.Elab.async.set o false) <|
    Lean.addDecl (.thmDecl certificate)
  let dependencies ← Lean.collectAxioms proofName
  unless dependencies.all (fun a => a == `propext || a == `Classical.choice || a == `Quot.sound) do
    throwError "unapproved axioms in Wasm execution theorem"
  liftIO <| IO.FS.writeBinFile output.getString (wasmBytes ir)

end Canonical.Certified
