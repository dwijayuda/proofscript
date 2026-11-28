import Canonical.Grammar

namespace Canonical

def bit (b : Bool) : Nat := if b then 1 else 0

def eval (x y : Nat) : Expr → Nat
  | .x => x % modulus
  | .y => y % modulus
  | .lit n => n % modulus
  | .add a b => (eval x y a + eval x y b) % modulus
  | .mul a b => (eval x y a * eval x y b) % modulus
  | .eq a b => bit (eval x y a == eval x y b)
  | .lt a b => bit (eval x y a < eval x y b)
  | .bool b => bit b
  | .ite c a b => if eval x y c != 0 then eval x y a else eval x y b

inductive Instr where
  | x | y | lit (n : Nat) | add | mul | eq | lt
  | localGet (index : Nat) | localSet (index : Nat) | call (index : Nat)
  | branch (yes no : List Instr)
  | memoryCell (second : Bool) (body : List Instr)
  | trap
  deriving Repr

def compile : Expr → List Instr
  | .x => [.x]
  | .y => [.y]
  | .lit n => [.lit n]
  | .add a b => compile a ++ compile b ++ [.add]
  | .mul a b => compile a ++ compile b ++ [.mul]
  | .eq a b => compile a ++ compile b ++ [.eq]
  | .lt a b => compile a ++ compile b ++ [.lt]
  | .bool b => [.lit (bit b)]
  | .ite c a b => compile c ++ [.branch (compile a) (compile b)]

-- A restricted abstract stack machine, NOT the official Wasm semantics.
def run (x y : Nat) : List Instr → List Nat → Option (List Nat)
  | [], s => some s
  | .x :: rest, s => run x y rest (x % modulus :: s)
  | .y :: rest, s => run x y rest (y % modulus :: s)
  | .lit n :: rest, s => run x y rest (n % modulus :: s)
  | .add :: rest, b :: a :: s => run x y rest ((a + b) % modulus :: s)
  | .mul :: rest, b :: a :: s => run x y rest ((a * b) % modulus :: s)
  | .eq :: rest, b :: a :: s => run x y rest (bit (a == b) :: s)
  | .lt :: rest, b :: a :: s => run x y rest (bit (a < b) :: s)
  | .branch yes no :: rest, c :: s => do
    let next ← if c != 0 then run x y yes s else run x y no s
    run x y rest next
  | _, _ => none
termination_by is _ => sizeOf is
decreasing_by all_goals simp_wf <;> omega

theorem compile_correct (e : Expr) (x y : Nat) (tail : List Instr) (stack : List Nat) :
    run x y (compile e ++ tail) stack =
      run x y tail (eval x y e :: stack) := by
  induction e generalizing tail stack with
  | x | y | lit _ => simp [compile, run, eval]
  | bool b => cases b <;> simp [compile, run, eval, bit, modulus]
  | add a b iha ihb | mul a b iha ihb | eq a b iha ihb | lt a b iha ihb =>
    simp [compile, List.append_assoc, iha, ihb, run, eval]
  | ite c a b ihc iha ihb =>
    have ha := iha [] stack
    have hb := ihb [] stack
    simp only [List.append_nil, run] at ha hb
    simp only [compile, List.append_assoc, List.singleton_append, ihc, run, eval, ha, hb]
    split <;> rfl

theorem compile_closed (e : Expr) (x y : Nat) :
    run x y (compile e) [] = some [eval x y e] := by
  simpa [run] using compile_correct e x y [] []

def tokens (s : String) : List String :=
  let a := s.replace "(" " ( "
  let b := a.replace ")" " ) "
  let c := b.replace "," " , "
  (c.splitOn " ").filter (fun t => !t.isEmpty)

inductive Target where
  | ps | lean | rust | python | js | ts | php | c | go | lua
  deriving Repr

def Target.ofString : String → Option Target
  | "ps" => some .ps
  | "lean" => some .lean
  | "rust" => some .rust
  | "python" => some .python
  | "js" => some .js
  | "ts" => some .ts
  | "php" => some .php
  | "c" => some .c
  | "go" => some .go
  | "lua" => some .lua
  | _ => none

def preamble : Target → String
  | .php => "<?php
declare(strict_types=1);
"
  | .c => "#include <stdint.h>
"
  | .go => "package calc

"
  | _ => ""

def headerBody : Target → String
  | .ps => "def calc(x,y) = "
  | .lean =>
    "def lit (n : Nat) : Nat := n % 4294967296\ndef add (p : Nat × Nat) : Nat := (p.1 + p.2) % 4294967296\ndef mul (p : Nat × Nat) : Nat := (p.1 * p.2) % 4294967296\ndef calculate (x y : Nat) : Nat := "
  | .rust =>
    "fn lit(n: u32) -> u32 { n }\nfn add(a: u32, b: u32) -> u32 { a.wrapping_add(b) }\nfn mul(a: u32, b: u32) -> u32 { a.wrapping_mul(b) }\npub fn calc(x: u32, y: u32) -> u32 {\n    "
  | .python =>
    "def lit(n):\n    return n % 4294967296\ndef add(a,b):\n    return (a+b) % 4294967296\ndef mul(a,b):\n    return (a*b) % 4294967296\ndef calc(x,y):\n    return "
  | .js =>
    "const lit = n => n >>> 0;\nconst add = (a,b) => (a+b) >>> 0;\nconst mul = (a,b) => Math.imul(a,b) >>> 0;\nexport function calc(x,y) {\n    return "

  | .ts => "const lit = (n: number): number => n >>> 0;\nconst add = (a: number,b: number): number => (a+b) >>> 0;\nconst mul = (a: number,b: number): number => Math.imul(a,b) >>> 0;\nexport function calc(x: number,y: number): number {\n    return "
  | .php => "function lit(int $n): int { return $n & 4294967295; }\nfunction add(int $a,int $b): int { return ($a+$b) & 4294967295; }\nfunction signed32(int $n): int { return $n >= 2147483648 ? $n - 4294967296 : $n; }\nfunction mul(int $a,int $b): int { return (signed32($a)*signed32($b)) & 4294967295; }\nfunction calc(int $x,int $y): int {\n    return "
  | .c => "static uint32_t lit(uint32_t n) { return n; }\nstatic uint32_t add(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a+b); }\nstatic uint32_t mul(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a*b); }\nuint32_t calc(uint32_t x,uint32_t y) {\n    return "
  | .go => "func lit(n uint32) uint32 { return n }\nfunc add(a,b uint32) uint32 { return a+b }\nfunc mul(a,b uint32) uint32 { return a*b }\nfunc Calc(x,y uint32) uint32 {\n    return "
  | .lua => "local function lit(n) return n & 0xffffffff end\nlocal function add(a,b) return (a+b) & 0xffffffff end\nlocal function mul(a,b) return (a*b) & 0xffffffff end\nlocal function calc(x,y)\n    return "

def footer : Target → String
  | .rust => "\n}\n"
  | .js => ";\n}\n"
  | .ts => ";\n}\n"
  | .php => ";\n}\n"
  | .c => ";\n}\n"
  | .go => "\n}\n"
  | .lua => "\nend\nreturn calc\n"
  | _ => "\n"

-- Each target uses a native conditional; alternatives are never evaluated
-- as eager helper arguments. Booleans use canonical 0/1 representations.
structure ConditionalSyntax where
  openCondition : String
  openThen : String
  openElse : String
  close : String
  testFirst : Bool := true

def conditionalSyntax : Target → ConditionalSyntax
  | .ps => ⟨"ite(", ",", ",", ")", true⟩
  | .lean => ⟨"(if ", " != 0 then ", " else ", ")", true⟩
  | .rust => ⟨"(if ", " != 0 { ", " } else { ", " })", true⟩
  | .python => ⟨"(", " if ", " != 0 else ", ")", false⟩
  | .go => ⟨"(func() uint32 { if ", " != 0 { return ", " }; return ", " })()", true⟩
  | .lua => ⟨"(function() if ", " ~= 0 then return ", " else return ", " end end)()", true⟩
  | _ => ⟨"((", ") != 0 ? ", " : ", ")", true⟩

def renderConditional (t : Target) (c a b : String) : String :=
  let layout := conditionalSyntax t
  let (first, second) := if layout.testFirst then (c, a) else (a, c)
  layout.openCondition ++ first ++ layout.openThen ++ second ++ layout.openElse ++ b ++ layout.close

def comparisonHelpers : Target → String
  | .ps => ""
  | .lean =>
    "def eqw (p : Nat × Nat) : Nat := if p.1 = p.2 then 1 else 0
" ++
    "def ltw (p : Nat × Nat) : Nat := if p.1 < p.2 then 1 else 0
"
  | .rust =>
    "fn eqw(a: u32, b: u32) -> u32 { (a == b) as u32 }
" ++
    "fn ltw(a: u32, b: u32) -> u32 { (a < b) as u32 }
"
  | .python =>
    "def eqw(a,b):
    return int(a == b)
" ++
    "def ltw(a,b):
    return int(a < b)
"
  | .js =>
    "const eqw = (a,b) => Number(a === b);
" ++
    "const ltw = (a,b) => Number(a < b);
"
  | .ts =>
    "const eqw = (a: number,b: number): number => Number(a === b);
" ++
    "const ltw = (a: number,b: number): number => Number(a < b);
"
  | .php =>
    "function eqw(int $a,int $b): int { return (int)($a === $b); }
" ++
    "function ltw(int $a,int $b): int { return (int)($a < $b); }
"
  | .c =>
    "static uint32_t eqw(uint32_t a,uint32_t b) { return a == b; }
" ++
    "static uint32_t ltw(uint32_t a,uint32_t b) { return a < b; }
"
  | .go =>
    "func eqw(a,b uint32) uint32 { if a == b { return 1 }; return 0 }
" ++
    "func ltw(a,b uint32) uint32 { if a < b { return 1 }; return 0 }
"
  | .lua =>
    "local function eqw(a,b) return (a == b) and 1 or 0 end
" ++
    "local function ltw(a,b) return (a < b) and 1 or 0 end
"

def usesComparisons : Expr → Bool
  | .eq .. | .lt .. => true
  | .add a b | .mul a b => usesComparisons a || usesComparisons b
  | .ite c a b => usesComparisons c || usesComparisons a || usesComparisons b
  | _ => false

def targetHeader (t : Target) (comparisons : Bool) : String :=
  preamble t ++ (if comparisons then comparisonHelpers t else "") ++ headerBody t

def render (t : Target) : Expr → String
  | .x => if let .php := t then "$x" else "x"
  | .y => if let .php := t then "$y" else "y"
  | .lit n => (if let .lean := t then "lit (" else "lit(") ++ toString n ++ ")"
  | .bool b => if b then "1" else "0"
  | e@(.add a b) | e@(.mul a b) | e@(.eq a b) | e@(.lt a b) =>
    let name := match e with
      | .add .. => "add" | .mul .. => "mul" | .eq .. => "eqw" | _ => "ltw"
    if let .lean := t then
      name ++ " (" ++ render t a ++ ", " ++ render t b ++ ")"
    else
      name ++ "(" ++ render t a ++ "," ++ render t b ++ ")"
  | .ite c a b => renderConditional t (render t c) (render t a) (render t b)

def emit (t : Target) (e : Expr) : String :=
  targetHeader t (usesComparisons e) ++ render t e ++ footer t

def consume (expected s : List Char) : Option (List Char) :=
  match expected, s with
  | [], rest => some rest
  | a :: ps, b :: rest => if a == b then consume ps rest else none
  | _, _ => none

def decimalStep (value : Nat) (digit : Char) : Nat :=
  value * 10 + (digit.toNat - '0'.toNat)

def parseDecimal (digits : List Char) : Option Nat :=
  if digits.isEmpty || !digits.all Char.isDigit then none
  else some (digits.foldl decimalStep 0)

-- Parse native conditionals directly instead of evaluating or rewriting a
-- target program. All other operators use the common call grammar.
def parseBodyStep (t : Target) (subparse : List Char → Option (Expr × List Char))
    (input : List Char) : Option (Expr × List Char) :=
  let take (s : String) (cs : List Char) := consume s.toList cs
  let call (name : String) := take (if let .lean := t then name ++ " (" else name ++ "(")
  let binary (name : String) (ctor : Expr → Expr → Expr) := do
    let chars ← call name input
    let (a, chars) ← subparse chars
    let chars ← take (if let .lean := t then ", " else ",") chars
    let (b, chars) ← subparse chars
    let chars ← take ")" chars
    some (ctor a b, chars)
  let conditional := do
    let layout := conditionalSyntax t
    let chars ← take layout.openCondition input
    let (first, chars) ← subparse chars
    let chars ← take layout.openThen chars
    let (second, chars) ← subparse chars
    let chars ← take layout.openElse chars
    let (b, chars) ← subparse chars
    let chars ← take layout.close chars
    if layout.testFirst then some (.ite first second b, chars)
    else some (.ite second first b, chars)
  let literal := do
    let chars ← call "lit" input
    let n ← parseDecimal (chars.takeWhile Char.isDigit)
    if n >= modulus then none else
      let tail ← take ")" (chars.dropWhile Char.isDigit)
      some (.lit n, tail)
  conditional <|> literal <|> binary "add" .add <|> binary "mul" .mul <|>
    binary "eqw" .eq <|> binary "ltw" .lt <|>
    ((take (if let .php := t then "$x" else "x") input).map (fun cs => (.x, cs))) <|>
    ((take (if let .php := t then "$y" else "y") input).map (fun cs => (.y, cs))) <|>
    ((take "0" input).map (fun cs => (.bool false, cs))) <|>
    ((take "1" input).map (fun cs => (.bool true, cs)))

def parseBody (t : Target) : Nat → List Char → Option (Expr × List Char)
  | 0, _ => none
  | fuel+1, input => parseBodyStep t (parseBody t fuel) input

def parseCandidate (t : Target) (s : String) : Option Expr := do
  if s.length > 16384 then none else
    let chars := s.toList
    let body ← consume (targetHeader t true).toList chars <|> consume (targetHeader t false).toList chars
    let (e, tail) ← parseBody t 128 body
    if tail == (footer t).toList then some e else none

def reconstruct (t : Target) (s : String) : Option Expr := do
  let e ← parseCandidate t s
  let _ ← infer e
  if emit t e == s then some e else none

-- Successful reconstruction binds the actual source text, not a sidecar.
theorem accepted_source_is_canonical (t : Target) (s : String) (e : Expr)
    (h : reconstruct t s = some e) : emit t e = s := by
  cases hc : parseCandidate t s with
  | none => simp [reconstruct, hc] at h
  | some p =>
    cases ht : infer p with
    | none => simp [reconstruct, hc, ht] at h
    | some ty =>
      by_cases hp : emit t p = s
      · have he : p = e := by simpa [reconstruct, hc, ht, hp] using h
        simpa [← he] using hp
      · simp [reconstruct, hc, ht, hp] at h

theorem accepted_source_typechecks (t : Target) (s : String) (e : Expr)
    (h : reconstruct t s = some e) : ∃ ty, infer e = some ty := by
  cases hc : parseCandidate t s with
  | none => simp [reconstruct, hc] at h
  | some p =>
    cases ht : infer p with
    | none => simp [reconstruct, hc, ht] at h
    | some ty =>
      by_cases hp : emit t p = s
      · have he : p = e := by simpa [reconstruct, hc, ht, hp] using h
        exact ⟨ty, he ▸ ht⟩
      · simp [reconstruct, hc, ht, hp] at h

-- Deterministic Wasm binary writer for exactly one (i32,i32)->i32 export.
-- Encoder correctness against the official binary grammar is still OPEN.
def uleb : Nat → Nat → List Nat
  | 0, _ => []
  | fuel + 1, n =>
    if n < 128 then [n] else (n % 128 + 128) :: uleb fuel (n / 128)

def unsigned (n : Nat) : List Nat := uleb 5 n

-- Fixed five-byte signed LEB32 (legal padded encoding).
def sleb32 (n : Nat) : List Nat :=
  let n := n % modulus
  let high := (n / 268435456) % 16
  [n % 128 + 128, (n / 128) % 128 + 128,
   (n / 16384) % 128 + 128, (n / 2097152) % 128 + 128,
   if high >= 8 then high + 112 else high]

def cellAddress (second : Bool) : Nat := if second then 4 else 0

def cellImmediate (second : Bool) : List Nat :=
  if second then [132,128,128,128,0] else [128,128,128,128,0]

def cellHeader (second : Bool) : List Nat := [127,65] ++ cellImmediate second

def memoryCellTail (second : Bool) : List Nat :=
  [2,0,65] ++ cellImmediate second ++ [40,2,0,11]

set_option maxHeartbeats 2000000

mutual
def encodeInstr : Instr → List Nat
  | .x => [32, 0]
  | .y => [32, 1]
  | .lit n => 65 :: sleb32 n
  | .add => [106]
  | .mul => [108]
  | .eq => [70]
  | .lt => [73]
  | .localGet index => [32, index]
  | .localSet index => [33, index]
  | .call index => [16, index]
  | .branch yes no => [4,127] ++ encodeCode yes ++ [5] ++ encodeCode no ++ [11]
  | .memoryCell second body =>
      2 :: (cellHeader second ++ (encodeCode body ++ 54 :: memoryCellTail second))
  | .trap => [0]
termination_by i => sizeOf i
decreasing_by all_goals simp_wf <;> omega

def encodeCode : List Instr → List Nat
  | [] => []
  | i :: is => encodeInstr i ++ encodeCode is
termination_by is => sizeOf is
decreasing_by all_goals simp_wf <;> omega
end

def wasmSection (id : Nat) (payload : List Nat) : List Nat :=
  [id] ++ unsigned payload.length ++ payload

structure FunctionBody where
  locals : Nat
  code : List Instr
  deriving Repr

def wasmMagic : List Nat := [0,97,115,109,1,0,0,0]

def wasmScalarType : List Nat := [1,96,2,127,127,1,127]

def encodeBody (function : FunctionBody) : List Nat :=
  (if function.locals = 0 then [0] else [1] ++ unsigned function.locals ++ [127]) ++
    encodeCode function.code ++ [11]

def encodeSized (payload : List Nat) : List Nat :=
  unsigned payload.length ++ payload

-- All functions use the same two-word signature and are ordered by source
-- declaration. Only the entry index is exported.
def wasmMemoryType : List Nat := [1,1,1,1]

def encodeModule (functions : List FunctionBody) (entry : Nat) (memory : Bool := false) : List Nat :=
  wasmMagic ++ wasmSection 1 wasmScalarType ++
  wasmSection 3 (unsigned functions.length ++ functions.map (fun _ => 0)) ++
  (if memory then wasmSection 5 wasmMemoryType else []) ++
  wasmSection 7 ([1,4,99,97,108,99,0] ++ unsigned entry) ++
  wasmSection 10 (unsigned functions.length ++ functions.flatMap (encodeSized ∘ encodeBody))

def bytesOf (bytes : List Nat) : ByteArray :=
  ByteArray.mk (bytes.map UInt8.ofNat |>.toArray)

def wasm (e : Expr) : List Nat := encodeModule [⟨0, compile e⟩] 0

def wasmBytes (e : Expr) : ByteArray := bytesOf (wasm e)

theorem canonical_identity (t : Target) (s : String) (e : Expr)
    (h : reconstruct t s = some e) :
    (reconstruct t s).map wasm = some (wasm e) := by
  simp [h]

def sample : Expr := .add (.mul .x (.lit 2)) .y

example : eval 4294967295 10 sample = 8 := by decide

#print axioms compile_correct
#print axioms compile_closed
#print axioms canonical_identity
#print axioms accepted_source_is_canonical
#print axioms accepted_source_typechecks

end Canonical
