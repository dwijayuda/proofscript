import Canonical.Scope
import Lean.Elab.Command
import Lean.Util.CollectAxioms

namespace Canonical.Extract

def wordModel (e : Canonical.Expr) (x y : UInt32) : UInt32 :=
  ⟨rustEval x.toBitVec y.toBitVec e⟩

theorem wordModel_correct (e : Canonical.Expr) (x y : UInt32) :
    (wordModel e x y).toNat = eval x.toNat y.toNat e := by
  change (rustEval x.toBitVec y.toBitVec e).toNat = eval x.toNat y.toNat e
  have hx : BitVec.ofNat 32 x.toNat = x.toBitVec := by
    apply BitVec.eq_of_toNat_eq
    exact Nat.mod_eq_of_lt x.toBitVec.isLt
  have hy : BitVec.ofNat 32 y.toNat = y.toBitVec := by
    apply BitVec.eq_of_toNat_eq
    exact Nat.mod_eq_of_lt y.toBitVec.isLt
  simpa only [hx, hy] using rust_model_correct e x.toNat y.toNat

theorem definition_correct (f : UInt32 → UInt32 → UInt32) (e : Canonical.Expr)
    (certificate : f = wordModel e) (x y : UInt32) :
    (f x y).toNat = eval x.toNat y.toNat e := by
  rw [certificate, wordModel_correct]

open Lean Elab Command

-- Recognize kernel expressions after elaboration. The operators and
-- standard typeclass instances are checked before accepting arguments.
def standardInstance (generic concrete : Name) (e : Lean.Expr) : Bool :=
  e.getAppFn.isConstOf generic && e.getAppArgs ==
    #[mkConst ``UInt32, mkConst concrete]

def bound (e : Canonical.Expr) : MetaM Canonical.Expr := do
  let some result := Scope.check e | throwError "extracted expression exceeds the scalar limits"
  return result

def extractBody (x y : Lean.Expr) :
    Nat → List Canonical.Expr → Lean.Expr → MetaM Canonical.Expr
  | 0, _, _ => throwError "Lean extraction depth exceeds 64"
  | fuel+1, locals, term =>
    let term := term.consumeMData
    if term == x then pure .x else if term == y then pure .y else
      match term with
      | .bvar i =>
        match locals[i]? with
        | some e => pure e
        | none => throwError "unbound Lean local"
      | .letE _ ty value body _ => do
        unless ty.isConstOf ``UInt32 do throwError "only UInt32 let bindings are supported"
        let e ← extractBody x y fuel locals value
        extractBody x y fuel (e :: locals) body
      | _ => do
        let op := term.getAppFn
        let args := term.getAppArgs
        let word := mkConst ``UInt32
        if op.isConstOf ``UInt32.ofNat || op.isConstOf ``OfNat.ofNat then
          let numeral ←
            if op.isConstOf ``UInt32.ofNat && args.size == 1 then pure args[0]!
            else if op.isConstOf ``OfNat.ofNat && args.size == 3 && args[0]! == word &&
                args[2]! == mkApp (mkConst ``UInt32.instOfNat) args[1]! then pure args[1]!
            else throwError "unsupported numeral or OfNat instance"
          let .lit (.natVal n) := numeral | throwError "expected a literal UInt32 numeral"
          if n < modulus then return .lit n else throwError "UInt32 literal outside the range"
        else
          let binary ←
            if args.size == 2 && op.isConstOf ``UInt32.add then pure (Canonical.Expr.add, 0)
            else if args.size == 2 && op.isConstOf ``UInt32.mul then pure (Canonical.Expr.mul, 0)
            else if args.size == 6 && args[0]! == word && args[1]! == word && args[2]! == word then
              if op.isConstOf ``HAdd.hAdd &&
                  standardInstance ``instHAdd ``instAddUInt32 args[3]! then
                pure (Canonical.Expr.add, 4)
              else if op.isConstOf ``HMul.hMul &&
                  standardInstance ``instHMul ``instMulUInt32 args[3]! then
                pure (Canonical.Expr.mul, 4)
              else throwError "unsupported Lean operation or typeclass instance"
            else throwError "unsupported Lean kernel term: {op}"
          let (ctor, i) := binary
          let a ← extractBody x y fuel locals args[i]!
          let b ← extractBody x y fuel locals args[i+1]!
          bound (ctor a b)

-- Quoting is used only to construct the statement sent to Lean's kernel.
-- A bug in extraction cannot make the reflexivity proof valid for the
-- wrong computational definition.
def quoteIR : Canonical.Expr → Lean.Expr
  | .x => mkConst ``Canonical.Expr.x
  | .y => mkConst ``Canonical.Expr.y
  | .lit n => mkApp (mkConst ``Canonical.Expr.lit) (mkNatLit n)
  | .bool b => mkApp (mkConst ``Canonical.Expr.bool) (toExpr b)
  | .add a b => mkApp2 (mkConst ``Canonical.Expr.add) (quoteIR a) (quoteIR b)
  | .mul a b => mkApp2 (mkConst ``Canonical.Expr.mul) (quoteIR a) (quoteIR b)
  | .eq a b => mkApp2 (mkConst ``Canonical.Expr.eq) (quoteIR a) (quoteIR b)
  | .lt a b => mkApp2 (mkConst ``Canonical.Expr.lt) (quoteIR a) (quoteIR b)
  | .ite c a b => mkApp3 (mkConst ``Canonical.Expr.ite) (quoteIR c) (quoteIR a) (quoteIR b)

def extractDefinition (name : Name) : MetaM Canonical.Expr := do
  let .defnInfo definition ← getConstInfo name |
    throwError "Lean extraction requires a transparent definition"
  unless definition.safety == .safe && definition.levelParams.isEmpty do
    throwError "Lean extraction requires a safe, monomorphic definition"
  if Lean.isNoncomputable (← getEnv) name then
    throwError "Lean extraction requires a computable definition"
  let word := mkConst ``UInt32
  let expected := Lean.Expr.forallE `x word (.forallE `y word word .default) .default
  unless definition.type == expected || (← Meta.isDefEq definition.type expected) do
    throwError "expected UInt32 → UInt32 → UInt32"
  unless (← Lean.collectAxioms name).all (· == `propext) do
    throwError "executable definition has unapproved axiom dependencies"
  Meta.lambdaTelescope definition.value fun args body => do
    let #[x,y] := args | throwError "expected two explicit lambda binders"
    extractBody x y 64 [] body

def certify (source : Syntax) (proof : Name) : CommandElabM Canonical.Expr := do
  let name ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo source
  let proofName := (← getCurrNamespace) ++ proof
  let (ir, certificate) ← liftTermElabM do
    let ir ← extractDefinition name
    let target := mkApp (mkConst ``wordModel) (quoteIR ir)
    let statement ← Meta.mkEq (mkConst name) target
    let value ← Meta.mkEqRefl target
    return (ir, { name := proofName, levelParams := [], type := statement, value := value })
  -- Wait for synchronous kernel checking before writing any source output.
  liftCoreM <| withOptions (fun o => Lean.Elab.async.set o false) <|
    Lean.addDecl (.thmDecl certificate)
  return ir

elab "#proofscript_extract " source:ident " as " proof:ident : command => do
  let _ ← certify source proof.getId

elab "#proofscript_extract " source:ident " as " proof:ident " to " output:str : command => do
  let ir ← certify source proof.getId
  let rendered := emit .ps ir
  unless reconstruct .ps rendered == some ir do throwError "extracted source did not reconstruct"
  liftIO <| IO.FS.writeFile output.getString rendered

end Canonical.Extract
