import Interpreter.Wasm.SmallStep
import Interpreter.Wasm.Validate
import Lean

namespace ProofScript.Talos

-- Decoder vocabulary for the canonical pure arithmetic ABI. The compiler
-- remains in canonical-mvp. This adapter produces only Talos proof inputs.
inductive Op where
  | x | y | const (word : UInt32) | add | mul
  deriving Repr, DecidableEq, Lean.ToExpr

def Op.instruction : Op → Wasm.Instruction
  | .x => .localGet 0
  | .y => .localGet 1
  | .const word => .const word
  | .add => .add
  | .mul => .mul

def readLength : Nat → Nat → List Nat → Option (Nat × List Nat)
  | 0, _, _ => none
  | _, _, [] => none
  | fuel+1, factor, b :: tail =>
    if b < 128 then
      if fuel = 0 && 16 ≤ b then none else some (factor*b, tail)
    else if b < 256 then do
      let (remainder, rest) ← readLength fuel (128*factor) tail
      some (factor*(b-128) + remainder, rest)
    else none

def peekCode (bytes : List Nat) : Option (List Nat) := do
  -- The magic, version, one function signature and calc export fix the ABI.
  let preamble := [0,97,115,109,1,0,0,0, 1,7,1,96,2,127,127,1,127,
    3,2,1,0, 7,8,1,4,99,97,108,99,0,0, 10]
  if bytes.take preamble.length ≠ preamble then none else
  let (sectionSize, content) ← readLength 5 1 (bytes.drop preamble.length)
  if sectionSize ≠ content.length then none else
  let 1 :: oneBody := content | none
  let (size, body) ← readLength 5 1 oneBody
  if size ≠ body.length then none else
  let 0 :: code := body | none
  some code

def readCode : Nat → List Nat → Option (List Op)
  | 0, _ => none
  | fuel+1, bytes =>
    match bytes with
    | [11] => some []
    | 32 :: 0 :: rest => (.x :: ·) <$> readCode fuel rest
    | 32 :: 1 :: rest => (.y :: ·) <$> readCode fuel rest
    | 106 :: rest => (.add :: ·) <$> readCode fuel rest
    | 108 :: rest => (.mul :: ·) <$> readCode fuel rest
    | 65 :: a :: b :: c :: d :: e :: rest =>
      if 128 ≤ a && a < 256 && 128 ≤ b && b < 256 &&
          128 ≤ c && c < 256 && 128 ≤ d && d < 256 &&
          (e < 8 || (120 ≤ e && e < 128)) then
        let word := a % 128 + 128*(b % 128) + 16384*(c % 128) +
          2097152*(d % 128) + 268435456*(e % 16)
        (.const (UInt32.ofNat word) :: ·) <$> readCode fuel rest
      else none
    | _ => none

def decode (bytes : List Nat) : Option (List Op) := do
  if bytes.length > 8192 then none else
  let code ← peekCode bytes
  readCode code.length code

def eval (x y : UInt32) : List Op → List UInt32 → Option (List UInt32)
  | [], stack => some stack
  | .x :: rest, stack => eval x y rest (x :: stack)
  | .y :: rest, stack => eval x y rest (y :: stack)
  | .const word :: rest, stack => eval x y rest (word :: stack)
  | .add :: rest, b :: a :: stack => eval x y rest ((a+b) :: stack)
  | .mul :: rest, b :: a :: stack => eval x y rest ((a*b) :: stack)
  | _, _ => none

open Wasm SmallStep

def running (store : MachineStore Unit) (x y : UInt32) (code : Program)
    (stack : List UInt32) : Config Unit :=
  let thread : ThreadState Unit :=
    { locals := ⟨[.i32 x,.i32 y], [], stack.map Value.i32⟩
      code := code
      resultArity := 1
      callerRemainder := [] }
  ⟨.running thread, store⟩

theorem arithmetic_steps (ops : List Op) (x y : UInt32) (stack result : List UInt32)
    (tail : Program) (store : MachineStore Unit) (h : eval x y ops stack = some result) :
    ∃ trace, Steps (running store x y (ops.map Op.instruction ++ tail) stack) trace
      (running store x y tail result) := by
  induction ops generalizing stack with
  | nil =>
    have he : stack = result := Option.some.inj h
    subst result
    exact ⟨[], .refl _⟩
  | cons op rest ih =>
    cases op with
    | x =>
      obtain ⟨trace, next⟩ := ih (x :: stack) h
      exact ⟨.instruction (.localGet 0) :: trace, .cons (.localGet rfl) next⟩
    | y =>
      obtain ⟨trace, next⟩ := ih (y :: stack) h
      exact ⟨.instruction (.localGet 1) :: trace, .cons (.localGet rfl) next⟩
    | const word =>
      obtain ⟨trace, next⟩ := ih (word :: stack) h
      exact ⟨.instruction (.const word) :: trace, .cons .const next⟩
    | add =>
      cases stack with
      | nil => contradiction
      | cons b stack =>
        cases stack with
        | nil => contradiction
        | cons a stack =>
          obtain ⟨trace, next⟩ := ih ((a+b) :: stack) h
          have add := Step.add (a := b) (b := a) (params := [.i32 x,.i32 y])
            (localValues := []) (values := stack.map Value.i32)
            (code := rest.map Op.instruction ++ tail) (store := store)
            (arity := 1) (remainder := []) (controls := []) (calls := [])
          rw [UInt32.add_comm b a] at add
          exact ⟨.instruction .add :: trace, .cons add next⟩
    | mul =>
      cases stack with
      | nil => contradiction
      | cons b stack =>
        cases stack with
        | nil => contradiction
        | cons a stack =>
          obtain ⟨trace, next⟩ := ih ((a*b) :: stack) h
          have mul := Step.mul (a := b) (b := a) (params := [.i32 x,.i32 y])
            (localValues := []) (values := stack.map Value.i32)
            (code := rest.map Op.instruction ++ tail) (store := store)
            (arity := 1) (remainder := []) (controls := []) (calls := [])
          rw [UInt32.mul_comm b a] at mul
          exact ⟨.instruction .mul :: trace, .cons mul next⟩

def scalarModule (ops : List Op) : Module :=
  let fn : Wasm.Function :=
    { params := [.i32,.i32]
      results := [.i32]
      typeIdx := some 0
      body := ops.map Op.instruction }
  { funcs := [fn]
    types := [⟨[.i32,.i32], [.i32]⟩]
    exports := [⟨"calc", 0⟩] }

def validates (ops : List Op) : Bool :=
  match (scalarModule ops).validate with
  | .ok () => true
  | .error _ => false

def initialStore (ops : List Op) : MachineStore Unit :=
  { runtime := { instances := #[{ module := scalarModule ops, host := {} }], entry := ⟨0⟩ }
    wasm := (scalarModule ops).initialStore }

def initial (ops : List Op) (x y : UInt32) : Config Unit :=
  running (initialStore ops) x y (ops.map Op.instruction) []

def calcIndex (m : Module) : Option Nat :=
  (m.exports.find? (fun entry => entry.name == "calc")).map (·.funcIdx)

theorem initial_abi (ops : List Op) (x y : UInt32) :
    initConfig {module := scalarModule ops, host := ({} : HostEnv Unit)} 0
      (scalarModule ops).initialStore [.i32 y,.i32 x] = .ok (initial ops x y) := by
  rfl

def Verifies (bytes : List Nat) (f : UInt32 → UInt32 → UInt32) : Prop :=
  ∃ ops, decode bytes = some ops ∧ validates ops = true ∧
    ∃ index, calcIndex (scalarModule ops) = some index ∧ ∀ x y,
      ∃ config, initConfig {module := scalarModule ops, host := ({} : HostEnv Unit)} index
        (scalarModule ops).initialStore [.i32 y,.i32 x] = .ok config ∧
      TerminatesWith config (fun values _ => values = [.i32 (f x y)]) ∧
      PartiallyMeetsOutcome config (fun outcome _ => outcome = .done [.i32 (f x y)])

theorem verifies (bytes : List Nat) (ops : List Op) (f : UInt32 → UInt32 → UInt32)
    (bound : decode bytes = some ops) (valid : validates ops = true)
    (compute : ∀ x y, eval x y ops [] = some [f x y]) :
    Verifies bytes f := by
  refine ⟨ops, bound, valid, 0, rfl, ?_⟩
  intro x y
  refine ⟨initial ops x y, initial_abi ops x y, ?_⟩
  obtain ⟨trace, steps⟩ :=
    arithmetic_steps ops x y [] [f x y] [] (initialStore ops) (compute x y)
  have start : Steps (initial ops x y) trace
      (running (initialStore ops) x y [] [f x y]) := by
    simpa [initial] using steps
  have finish : Step (running (initialStore ops) x y [] [f x y])
      (.administrative .finish) ⟨.done [.i32 (f x y)], initialStore ops⟩ := .finish
  have done := Steps.trans start (.single finish)
  refine ⟨⟨trace ++ [.administrative .finish], _, _, done, rfl⟩, ?_⟩
  intro otherTrace outcome store steps
  exact (steps_outcome_deterministic steps (outcome₂ := .done _) done).1

end ProofScript.Talos

namespace ProofScript.Talos

open Lean Elab Command

elab "#proofscript_talos " input:str " for " source:ident " as " proof:ident : command => do
  let name ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo source
  let .defnInfo definition ← getConstInfo name |
    throwError "the source must be a transparent Lean definition"
  unless definition.safety == .safe && definition.levelParams.isEmpty do
    throwError "the source must be safe and monomorphic"
  unless (← Lean.collectAxioms name).all (· == `propext) do
    throwError "unapproved source axiom dependencies"
  let bytes ← liftIO <| IO.FS.readBinFile input.getString
  let raw := bytes.data.toList.map UInt8.toNat
  let some ops := decode raw | throwError "unsupported arithmetic Wasm artifact"
  unless validates ops do
    throwError "Talos rejected the Wasm module"
  let proofName := (← getCurrNamespace) ++ proof.getId
  let certificate ← liftTermElabM do
    let bytesExpr := toExpr raw
    let opsExpr := toExpr ops
    let sourceExpr := mkConst name
    let decoded := mkApp (mkConst ``decode) bytesExpr
    let someOps ← Meta.mkAppM ``Option.some #[opsExpr]
    let bound ← Meta.mkDecideProof (← Meta.mkEq decoded someOps)
    let validation := mkApp (mkConst ``validates) opsExpr
    let valid ← Meta.mkDecideProof (← Meta.mkEq validation (toExpr true))
    let word := mkConst ``UInt32
    let compute ← Meta.withLocalDeclD `x word fun x =>
      Meta.withLocalDeclD `y word fun y => do
        let output ← Meta.mkAppM ``List.singleton #[mkApp2 sourceExpr x y]
        let expected ← Meta.mkAppM ``Option.some #[output]
        let result := mkApp4 (mkConst ``eval) x y opsExpr (toExpr ([] : List UInt32))
        unless ← Meta.isDefEq result expected do
          throwError "the artifact does not compute the Lean definition"
        Meta.mkLambdaFVars #[x,y] (← Meta.mkEqRefl expected)
    let value ← Meta.mkAppM ``verifies #[bytesExpr, opsExpr, sourceExpr, bound, valid, compute]
    return {name := proofName, levelParams := [], type := ← Meta.inferType value, value}
  liftCoreM <| withOptions (fun o => Lean.Elab.async.set o false) <|
    Lean.addDecl (.thmDecl certificate)
  unless (← Lean.collectAxioms proofName).all
      (fun dependency => dependency == `propext || dependency == `Classical.choice || dependency == `Quot.sound) do
    throwError "the Talos artifact theorem contains unapproved dependencies"

end ProofScript.Talos
