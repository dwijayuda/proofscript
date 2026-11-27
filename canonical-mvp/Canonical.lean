import Canonical.Grammar

namespace Canonical

def eval (x y : Nat) : Expr → Nat
  | .x => x % modulus
  | .y => y % modulus
  | .lit n => n % modulus
  | .add a b => (eval x y a + eval x y b) % modulus
  | .mul a b => (eval x y a * eval x y b) % modulus

inductive Instr where
  | x | y | lit (n : Nat) | add | mul
  deriving Repr

def compile : Expr → List Instr
  | .x => [.x]
  | .y => [.y]
  | .lit n => [.lit n]
  | .add a b => compile a ++ compile b ++ [.add]
  | .mul a b => compile a ++ compile b ++ [.mul]

-- A restricted abstract stack machine, NOT the official Wasm semantics.
def run (x y : Nat) : List Instr → List Nat → Option (List Nat)
  | [], s => some s
  | .x :: rest, s => run x y rest (x % modulus :: s)
  | .y :: rest, s => run x y rest (y % modulus :: s)
  | .lit n :: rest, s => run x y rest (n % modulus :: s)
  | .add :: rest, b :: a :: s => run x y rest ((a + b) % modulus :: s)
  | .mul :: rest, b :: a :: s => run x y rest ((a * b) % modulus :: s)
  | _, _ => none

theorem compile_correct (e : Expr) (x y : Nat) (tail : List Instr) (stack : List Nat) :
    run x y (compile e ++ tail) stack =
      run x y tail (eval x y e :: stack) := by
  induction e generalizing tail stack with
  | x => rfl
  | y => rfl
  | lit n => rfl
  | add a b iha ihb =>
    simp [compile, List.append_assoc, iha, ihb, run, eval]
  | mul a b iha ihb =>
    simp [compile, List.append_assoc, iha, ihb, run, eval]

theorem compile_closed (e : Expr) (x y : Nat) :
    run x y (compile e) [] = some [eval x y e] := by
  simpa [run] using compile_correct e x y [] []

def render : Expr → String
  | .x => "x"
  | .y => "y"
  | .lit n => "lit(" ++ toString n ++ ")"
  | .add a b => "add(" ++ render a ++ "," ++ render b ++ ")"
  | .mul a b => "mul(" ++ render a ++ "," ++ render b ++ ")"

def tokens (s : String) : List String :=
  let a := s.replace "(" " ( "
  let b := a.replace ")" " ) "
  let c := b.replace "," " , "
  (c.splitOn " ").filter (fun t => !t.isEmpty)

-- The actual text pipeline uses the typed, verified token grammar.
def parseExpr (fuel : Nat) (ts : List String) : Option (Expr × List Token) := do
  let typed ← ts.mapM lexToken
  parseTokens fuel typed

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

def header : Target → String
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
  | .php => "<?php\ndeclare(strict_types=1);\nfunction lit(int $n): int { return $n & 4294967295; }\nfunction add(int $a,int $b): int { return ($a+$b) & 4294967295; }\nfunction signed32(int $n): int { return $n >= 2147483648 ? $n - 4294967296 : $n; }\nfunction mul(int $a,int $b): int { return (signed32($a)*signed32($b)) & 4294967295; }\nfunction calc(int $x,int $y): int {\n    return "
  | .c => "#include <stdint.h>\nstatic uint32_t lit(uint32_t n) { return n; }\nstatic uint32_t add(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a+b); }\nstatic uint32_t mul(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a*b); }\nuint32_t calc(uint32_t x,uint32_t y) {\n    return "
  | .go => "package calc\n\nfunc lit(n uint32) uint32 { return n }\nfunc add(a,b uint32) uint32 { return a+b }\nfunc mul(a,b uint32) uint32 { return a*b }\nfunc Calc(x,y uint32) uint32 {\n    return "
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

def renderLean : Expr → String
  | .x => "x"
  | .y => "y"
  | .lit n => "lit (" ++ toString n ++ ")"
  | .add a b => "add (" ++ renderLean a ++ ", " ++ renderLean b ++ ")"
  | .mul a b => "mul (" ++ renderLean a ++ ", " ++ renderLean b ++ ")"

def renderPHP : Expr → String
  | .x => "$x"
  | .y => "$y"
  | .lit n => "lit(" ++ toString n ++ ")"
  | .add a b => "add(" ++ renderPHP a ++ "," ++ renderPHP b ++ ")"
  | .mul a b => "mul(" ++ renderPHP a ++ "," ++ renderPHP b ++ ")"

def emit (t : Target) (e : Expr) : String :=
  header t ++ (match t with | .lean => renderLean e | .php => renderPHP e | _ => render e) ++ footer t

-- Read the actual code. The entire wrapper and canonical re-render must agree.
-- No IR sidecar, comments or original expression is used by this parser.
def parseCandidate (t : Target) (s : String) : Option Expr := do
  if s.length > 16384 then none else
    match s.splitOn (header t) with
    | ["", body] =>
      -- Tokenize the body, removing exactly the required final suffix.
      -- For newline-only suffixes, the expression itself is a single line.
      match body.splitOn (footer t) with
      | [expression, ""] =>
        let (e, remaining) ← parseExpr 128 (tokens (match t with | .php => expression.replace "$x" "x" |>.replace "$y" "y" | _ => expression))
        if remaining.isEmpty then some e else none
      | _ => none
    | _ => none

def reconstruct (t : Target) (s : String) : Option Expr := do
  let e ← parseCandidate t s
  if emit t e == s then some e else none

-- Successful reconstruction binds the actual source text, not a sidecar.
theorem accepted_source_is_canonical (t : Target) (s : String) (e : Expr)
    (h : reconstruct t s = some e) : emit t e = s := by
  cases hc : parseCandidate t s with
  | none => simp [reconstruct, hc] at h
  | some p =>
    by_cases hp : emit t p = s
    · have he : p = e := by simpa [reconstruct, hc, hp] using h
      simpa [← he] using hp
    · simp [reconstruct, hc, hp] at h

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

def encodeInstr : Instr → List Nat
  | .x => [32, 0]
  | .y => [32, 1]
  | .lit n => 65 :: sleb32 n
  | .add => [106]
  | .mul => [108]

def wasmSection (id : Nat) (payload : List Nat) : List Nat :=
  [id] ++ unsigned payload.length ++ payload

def wasm (e : Expr) : List Nat :=
  let body := [0] ++ (compile e).flatMap encodeInstr ++ [11]
  [0,97,115,109,1,0,0,0] ++
  wasmSection 1 [1,96,2,127,127,1,127] ++
  wasmSection 3 [1,0] ++
  wasmSection 7 [1,4,99,97,108,99,0,0] ++
  wasmSection 10 ([1] ++ unsigned body.length ++ body)

def wasmBytes (e : Expr) : ByteArray :=
  ByteArray.mk ((wasm e).map UInt8.ofNat |>.toArray)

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

end Canonical
