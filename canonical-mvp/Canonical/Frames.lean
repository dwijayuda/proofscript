import Canonical.Framing

namespace Canonical.Frames

def iterationCode (depth stepIndex : Nat) (body : List Instr) : List Instr :=
  [.lit stepIndex, .localSet (depth+2)] ++ body ++ [.localSet (depth+3)]

def loopCode (depth count : Nat) (body : List Instr) : List Instr :=
  (List.range count).flatMap (fun n => iterationCode depth n body)

def pairCode (index first second fallback : List Instr) : List Instr :=
  index ++ [.lit 0, .eq, .branch [.memoryCell false first]
    (index ++ [.lit 1, .eq, .branch [.memoryCell true second] fallback])]

def compileTerm (depth : Nat) : Scope.Term → List Instr
  | .x => [.x]
  | .y => [.y]
  | .word n => [.lit n]
  | .bool b => [.lit (bit b)]
  | .add a b => compileTerm depth a ++ compileTerm depth b ++ [.add]
  | .mul a b => compileTerm depth a ++ compileTerm depth b ++ [.mul]
  | .eq a b => compileTerm depth a ++ compileTerm depth b ++ [.eq]
  | .lt a b => compileTerm depth a ++ compileTerm depth b ++ [.lt]
  | .ite c a b => compileTerm depth c ++ [.branch (compileTerm depth a) (compileTerm depth b)]
  | .localRef index => [.localGet (depth + 1 - index)]
  | .bind a b => compileTerm depth a ++ [.localSet (depth+2)] ++ compileTerm (depth+1) b
  | .call index a b => compileTerm depth a ++ compileTerm depth b ++ [.call index]
  | .readPair index a b fallback =>
    pairCode (compileTerm depth index) (compileTerm depth a) (compileTerm depth b)
      (compileTerm depth fallback)
  | .checkedPair index a b =>
    pairCode (compileTerm depth index) (compileTerm depth a) (compileTerm depth b) [.trap]
  | .boundedLoop count initial step =>
    -- The lexical order is accumulator (index 0), then counter (index 1).
    compileTerm depth initial ++ [.localSet (depth+3)] ++
      loopCode depth (min count 16) (compileTerm (depth+2) step) ++ [.localGet (depth+3)]

-- Reject source-level expansion ahead of allocating an unrolled program.
-- These costs bound instruction nodes, including both branch bodies.
def cost : Scope.Term → Nat
  | .x | .y | .word _ | .bool _ | .localRef _ => 1
  | .add a b | .mul a b | .eq a b | .lt a b | .bind a b | .call _ a b =>
    cost a + cost b + 1
  | .ite c a b => cost c + cost a + cost b + 1
  | .readPair i a b fallback => 2 * cost i + cost a + cost b + cost fallback + 8
  | .checkedPair i a b => 2 * cost i + cost a + cost b + 9
  | .boundedLoop n initial step => cost initial + min n 16 * (cost step + 3) + 2

def slots : Scope.Term → Nat
  | .x | .y | .word _ | .bool _ | .localRef _ => 0
  | .add a b | .mul a b | .eq a b | .lt a b | .call _ a b => max (slots a) (slots b)
  | .ite c a b => max (slots c) (max (slots a) (slots b))
  | .bind a b => max (slots a) (slots b + 1)
  | .readPair index a b fallback => max (slots index) (max (slots a) (max (slots b) (slots fallback)))
  | .checkedPair i a b => max (slots i) (max (slots a) (slots b))
  | .boundedLoop _ a b => max (slots a) (slots b + 2)

def lowerFunction (term : Scope.Term) : FunctionBody :=
  ⟨slots term, compileTerm 0 term⟩

-- Project guarded loads to a total expression just for static checking.
-- Both cells must type-check at the same type. The lowered program uses
-- the original term, so the fallback here cannot erase a runtime trap.
def forTypecheck : Scope.Term → Scope.Term
  | .x => .x | .y => .y
  | .word n => .word n
  | .bool b => .bool b
  | .localRef i => .localRef i
  | .add a b => .add (forTypecheck a) (forTypecheck b)
  | .mul a b => .mul (forTypecheck a) (forTypecheck b)
  | .eq a b => .eq (forTypecheck a) (forTypecheck b)
  | .lt a b => .lt (forTypecheck a) (forTypecheck b)
  | .ite c a b => .ite (forTypecheck c) (forTypecheck a) (forTypecheck b)
  | .bind a b => .bind (forTypecheck a) (forTypecheck b)
  | .call i a b => .call i (forTypecheck a) (forTypecheck b)
  | .readPair i a b f => .readPair (forTypecheck i) (forTypecheck a) (forTypecheck b) (forTypecheck f)
  | .checkedPair i a b =>
    let first := forTypecheck a
    .readPair (forTypecheck i) first (forTypecheck b) first
  | .boundedLoop n a b => .boundedLoop n (forTypecheck a) (forTypecheck b)

-- Require the same source-level typing and acyclic call graph checks as
-- the scalar projection before emitting explicit frames.
def lowerProgram (p : Scope.Program) : Option (List FunctionBody) := do
  let terms := p.helpers ++ [p.entry]
  if (terms.map cost).sum > 32768 then none else
  let _ ← Scope.lowerProgram ⟨p.helpers.map forTypecheck, forTypecheck p.entry⟩
  let functions := terms.map lowerFunction
  if functions.all (fun f => f.locals ≤ 126) then some functions else none

def readSized (bytes : List Nat) : Option (List Nat × List Nat) := do
  let (size, tail) ← readCanonicalLength bytes
  if size ≤ tail.length then some (tail.take size, tail.drop size) else none

def readSection (id : Nat) (bytes : List Nat) : Option (List Nat × List Nat) := do
  let first :: rest := bytes | none
  if first = id then readSized rest else none

def parseLocals : List Nat → Option (Nat × List Nat)
  | 0 :: rest => some (0, rest)
  | 1 :: rest => do
    let (n, 127 :: instructions) ← readCanonicalLength rest | none
    if 1 ≤ n ∧ n ≤ 126 then some (n, instructions) else none
  | _ => none

def parseBody (position : Nat) (bytes : List Nat) : Option FunctionBody := do
  let (count, instructions) ← parseLocals bytes
  let code ← decodeUntilEnd instructions
  if stackEffectWith count position true code 0 = some 1 then some ⟨count, code⟩ else none

def readBodies (position : Nat) : Nat → List Nat → Option (List FunctionBody × List Nat)
  | 0, bytes => some ([], bytes)
  | count+1, bytes => do
    let (bytes, rest) ← readSized bytes
    let fn ← parseBody position bytes
    let (next, tail) ← readBodies (position+1) count rest
    some (fn :: next, tail)

def decode (bytes : List Nat) : Option (List FunctionBody) := do
  if bytes.take 8 != wasmMagic then none else
  let (typeBytes, tail) ← readSection 1 (bytes.drop 8)
  if typeBytes != wasmScalarType then none else
  let (functionBytes, tail) ← readSection 3 tail
  let (n, types) ← readCanonicalLength functionBytes
  if n = 0 || n > 33 || types != List.replicate n 0 then none else
  let (memoryBytes, tail) ← readSection 5 tail
  if memoryBytes != wasmMemoryType then none else
  let (exportBytes, tail) ← readSection 7 tail
  if exportBytes != [1,4,99,97,108,99,0,n-1] then none else
  let (codeBytes, []) ← readSection 10 tail | none
  let (codeCount, bodies) ← readCanonicalLength codeBytes
  if codeCount != n then none else
  let (fns, []) ← readBodies 0 n bodies | none
  some fns

-- Each function sees only its own local slots. Its call table contains
-- already interpreted earlier functions, so no recursion or dynamic
-- target lookup is needed in the host.
structure State (α : Type) where
  locals : List α
  stack : List α

def execute (x y : Nat) (calls : List (Nat → Nat → Option Nat)) :
    List Instr → State Nat → Option (State Nat)
  | [], state => some state
  | .x :: rest, state => execute x y calls rest { state with stack := x % modulus :: state.stack }
  | .y :: rest, state => execute x y calls rest { state with stack := y % modulus :: state.stack }
  | .lit n :: rest, state =>
    execute x y calls rest { state with stack := n % modulus :: state.stack }
  | .add :: rest, ⟨ls, b :: a :: stack⟩ =>
    execute x y calls rest ⟨ls, (a+b) % modulus :: stack⟩
  | .mul :: rest, ⟨ls, b :: a :: stack⟩ =>
    execute x y calls rest ⟨ls, (a*b) % modulus :: stack⟩
  | .eq :: rest, ⟨ls, b :: a :: stack⟩ =>
    execute x y calls rest ⟨ls, bit (a == b) :: stack⟩
  | .lt :: rest, ⟨ls, b :: a :: stack⟩ =>
    execute x y calls rest ⟨ls, bit (a < b) :: stack⟩
  | .localGet index :: rest, state => do
    let value ← state.locals[index-2]?
    execute x y calls rest { state with stack := value :: state.stack }
  | .localSet index :: rest, ⟨ls, value :: stack⟩ =>
    execute x y calls rest ⟨ls.set (index-2) value, stack⟩
  | .call index :: rest, ⟨ls, b :: a :: stack⟩ => do
    let fn ← calls[index]?
    let value ← fn a b
    execute x y calls rest ⟨ls, value :: stack⟩
  | .branch yes no :: rest, ⟨ls, c :: stack⟩ => do
    let next ← if c != 0 then execute x y calls yes ⟨ls, stack⟩ else execute x y calls no ⟨ls, stack⟩
    execute x y calls rest next
  | .memoryCell _ body :: rest, state => do
    let written ← execute x y calls body state
    execute x y calls rest written
  | _, _ => none
termination_by code _ => sizeOf code
decreasing_by all_goals simp_wf <;> omega

def invoke (fn : FunctionBody) (calls : List (Nat → Nat → Option Nat)) (x y : Nat) : Option Nat := do
  let ⟨_, [result]⟩ ← execute x y calls fn.code ⟨List.replicate fn.locals 0, []⟩ | none
  some result

def callTable (calls : List (Nat → Nat → Option Nat)) :
    List FunctionBody → List (Nat → Nat → Option Nat)
  | [] => calls
  | fn :: rest => callTable (calls ++ [invoke fn calls]) rest

def runModule (fns : List FunctionBody) (x y : Nat) : Option Nat := do
  let entry ← (callTable [] fns).getLast?
  entry x y

def build (source : String) : Option ByteArray := do
  let p ← Scope.parseProgram source
  let functions ← lowerProgram p
  let bytes := encodeModule functions (functions.length-1) true
  let _ ← decode bytes
  some (bytesOf bytes)

end Canonical.Frames
