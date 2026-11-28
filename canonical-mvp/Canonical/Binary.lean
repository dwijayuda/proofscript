import Canonical.Semantics

namespace Canonical

set_option maxHeartbeats 2000000

-- Independent decoder for the canonical five-byte signed LEB32 fragment.
-- Result is a word bit pattern, not a signed host integer.
def decodePadded (a b c d e : Nat) : Option Nat :=
  if 128 ≤ a && a < 256 && 128 ≤ b && b < 256 &&
     128 ≤ c && c < 256 && 128 ≤ d && d < 256 &&
     (e < 8 || (120 ≤ e && e < 128)) then
    some (a % 128 + 128 * (b % 128) + 16384 * (c % 128) +
      2097152 * (d % 128) + 268435456 * (e % 16))
  else none

def decodeOne (bytes : List Nat) : Option (Instr × List Nat) := do
  let opcode :: rest := bytes | none
  if opcode = 32 then
    let index :: tail := rest | none
    if index = 0 then some (.x, tail)
    else if index = 1 then some (.y, tail)
    else if 2 ≤ index ∧ index < 128 then some (.localGet index, tail) else none
  else if opcode = 33 then
    let index :: tail := rest | none
    if 2 ≤ index ∧ index < 128 then some (.localSet index, tail) else none
  else if opcode = 16 then
    let index :: tail := rest | none
    if index < 128 then some (.call index, tail) else none
  else if opcode = 65 then
    let a :: b :: c :: d :: e :: tail := rest | none
    let n ← decodePadded a b c d e
    some (.lit n, tail)
  else if opcode = 106 then some (.add, rest)
  else if opcode = 108 then some (.mul, rest)
  else if opcode = 70 then some (.eq, rest)
  else if opcode = 73 then some (.lt, rest)
  else if opcode = 0 then some (.trap, rest)
  else none

set_option maxHeartbeats 1500000 in
theorem decode_literal (n : Nat) (h : n < modulus) (rest : List Nat) :
    decodeOne (encodeInstr (.lit n) ++ rest) = some (.lit n, rest) := by
  have hn : n % modulus = n := Nat.mod_eq_of_lt h
  have hh : n / 268435456 < 16 := by unfold modulus at h; omega
  have hm : n / 268435456 % 16 = n / 268435456 := Nat.mod_eq_of_lt hh
  have ha : n % 128 + 128 < 256 := by omega
  have hb : n / 128 % 128 + 128 < 256 := by omega
  have hc : n / 16384 % 128 + 128 < 256 := by omega
  have hd : n / 2097152 % 128 + 128 < 256 := by omega
  have hsum : n % 128 + 128 * (n / 128 % 128) +
      16384 * (n / 16384 % 128) + 2097152 * (n / 2097152 % 128) +
      268435456 * (n / 268435456) = n := by omega
  have h1 : (n % 128 + 128) % 128 = n % 128 := by omega
  have h2 : (n / 128 % 128 + 128) % 128 = n / 128 % 128 := by omega
  have h3 : (n / 16384 % 128 + 128) % 128 = n / 16384 % 128 := by omega
  have h4 : (n / 2097152 % 128 + 128) % 128 = n / 2097152 % 128 := by omega
  have hp : decodePadded (n % 128 + 128) (n / 128 % 128 + 128)
      (n / 16384 % 128 + 128) (n / 2097152 % 128 + 128)
      (if 8 ≤ n / 268435456 then n / 268435456 + 112 else n / 268435456) =
      some n := by
    by_cases hs : 8 ≤ n / 268435456
    · have hl : 120 ≤ n / 268435456 + 112 := by omega
      have hu : n / 268435456 + 112 < 128 := by omega
      have he : (n / 268435456 + 112) % 16 = n / 268435456 := by omega
      simp [decodePadded, hs, ha, hb, hc, hd, hl, hu, h1, h2, h3, h4, he, hsum]
    · have hl : n / 268435456 < 8 := by omega
      simp [decodePadded, hs, ha, hb, hc, hd, hl, h1, h2, h3, h4, hm, hsum]
  simp [encodeInstr, sleb32, hn, hm, decodeOne, hp]

mutual
def instrValid : Instr → Prop
  | .lit n => n < modulus
  | .localGet index | .localSet index => 2 ≤ index ∧ index < 128
  | .call index => index < 128
  | .branch yes no => codeValid yes ∧ codeValid no
  | .memoryCell _ body => codeValid body
  | _ => True
termination_by i => sizeOf i
decreasing_by all_goals simp_wf <;> omega

def codeValid : List Instr → Prop
  | [] => True
  | i :: is => instrValid i ∧ codeValid is
termination_by is => sizeOf is
decreasing_by all_goals simp_wf <;> omega
end

theorem codeValid_append (as bs : List Instr) :
    codeValid (as ++ bs) ↔ codeValid as ∧ codeValid bs := by
  induction as with
  | nil => simp [codeValid]
  | cons a as ih => simp [codeValid, ih, and_assoc]

theorem compiled_valid (e : Expr) (h : validLiterals e) : codeValid (compile e) := by
  induction e with
  | x | y => simp [compile, codeValid, instrValid]
  | lit n => simpa [compile, codeValid, instrValid, validLiterals] using h
  | bool b => simp [compile, codeValid, instrValid, bit_in_range]
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    simp [compile, codeValid_append, codeValid, instrValid, ia h.1, ib h.2]
  | ite c a b ic ia ib =>
    simp [compile, codeValid_append, codeValid, instrValid, ic h.1, ia h.2.1, ib h.2.2]

def stripBytes (expected bytes : List Nat) : Option (List Nat) :=
  if bytes.take expected.length = expected then some (bytes.drop expected.length) else none

theorem strip_bytes_prefix (expected bytes : List Nat) :
    stripBytes expected (expected ++ bytes) = some bytes := by
  simp [stripBytes, List.take_left, List.drop_left]

def readCellHeader (input : List Nat) : Option (Bool × List Nat) :=
  (stripBytes (cellHeader false) input).map (fun tail => (false, tail)) <|>
    (stripBytes (cellHeader true) input).map (fun tail => (true, tail))

theorem cell_header_roundtrip (second : Bool) (tail : List Nat) :
    readCellHeader (cellHeader second ++ tail) = some (second, tail) := by
  cases second
  · simp [readCellHeader, strip_bytes_prefix]
  · have unequal : stripBytes (cellHeader false) (cellHeader true ++ tail) = none := by
      rfl
    simp [readCellHeader, unequal, strip_bytes_prefix]

-- The actual byte decoder identifies explicitly delimited instruction
-- sequences. The recursively decoded arms must each reach their own marker.
def decodeBlock (stop : Nat) : Nat → List Nat → Option (List Instr × List Nat)
  | 0, _ => none
  | _+1, [] => none
  | fuel+1, b :: bytes =>
    if b == stop then some ([], bytes)
    else if b == 2 then do
      let (second, body) ← readCellHeader bytes
      let (cell, remainder) ← decodeBlock 54 fuel body
      let tail ← stripBytes (memoryCellTail second) remainder
      let (code, tail) ← decodeBlock stop fuel tail
      some (.memoryCell second cell :: code, tail)
    else if b == 4 then do
      let 127 :: bytes := bytes | none
      let (yes, tail) ← decodeBlock 5 fuel bytes
      let (no, tail) ← decodeBlock 11 fuel tail
      let (is, tail) ← decodeBlock stop fuel tail
      some (.branch yes no :: is, tail)
    else do
      let (i, rest) ← decodeOne (b :: bytes)
      let (is, tail) ← decodeBlock stop fuel rest
      some (i :: is, tail)

theorem encodeCode_cons (i : Instr) (is : List Instr) :
    encodeCode (i :: is) = encodeInstr i ++ encodeCode is := by simp [encodeCode]

set_option maxHeartbeats 2000000 in
theorem decode_block_roundtrip (is : List Instr) (stop fuel : Nat) (rest : List Nat)
    (hs : stop = 5 ∨ stop = 11 ∨ stop = 54) (hf : (encodeCode is).length < fuel)
    (hv : codeValid is) :
    decodeBlock stop fuel (encodeCode is ++ stop :: rest) = some (is, rest) := by
  induction fuel generalizing is stop rest with
  | zero => omega
  | succ fuel ih =>
    cases is with
    | nil => simp [encodeCode, decodeBlock]
    | cons i is =>
      rw [encodeCode_cons] at hf ⊢
      have ht : codeValid is := (codeValid.eq_2 i is ▸ hv).2
      have hi : instrValid i := (codeValid.eq_2 i is ▸ hv).1
      have recurse (h : (encodeCode is).length < fuel) :=
        ih is stop rest hs h ht
      cases i with
      | x | y | add | mul | eq | lt | trap =>
        have h : (encodeCode is).length < fuel := by simp [encodeInstr] at hf; omega
        rcases hs with rfl | rfl | rfl <;>
          simp [encodeInstr, decodeBlock, decodeOne, recurse h]
      | localGet index | localSet index =>
        have h : (encodeCode is).length < fuel := by simp [encodeInstr] at hf; omega
        have hi' : 2 ≤ index ∧ index < 128 := by simpa [instrValid] using hi
        have hn0 : index ≠ 0 := by omega
        have hn1 : index ≠ 1 := by omega
        rcases hs with rfl | rfl | rfl <;>
          simp [encodeInstr, decodeBlock, decodeOne, hi', hn0, hn1, recurse h]
      | call index =>
        have h : (encodeCode is).length < fuel := by simp [encodeInstr] at hf; omega
        have hi' : index < 128 := by simpa [instrValid] using hi
        rcases hs with rfl | rfl | rfl <;>
          simp [encodeInstr, decodeBlock, decodeOne, hi', recurse h]
      | lit n =>
        have h : (encodeCode is).length < fuel := by simp [encodeInstr, sleb32] at hf; omega
        have hd := decode_literal n (by simpa [instrValid] using hi) (encodeCode is ++ stop :: rest)
        rw [List.append_assoc, encodeInstr]
        change decodeBlock stop (fuel + 1) (65 :: (sleb32 n ++ (encodeCode is ++ stop :: rest))) = _
        simp only [encodeInstr, List.cons_append] at hd
        rcases hs with rfl | rfl | rfl <;>
          simp [decodeBlock, hd, recurse h]
      | branch yes no =>
        have hvalid : codeValid yes ∧ codeValid no := by simpa [instrValid] using hi
        simp [encodeInstr] at hf
        have hy : (encodeCode yes).length < fuel := by omega
        have hn : (encodeCode no).length < fuel := by omega
        have ht' : (encodeCode is).length < fuel := by omega
        have dy := ih yes 5
          (encodeCode no ++ 11 :: (encodeCode is ++ stop :: rest)) (.inl rfl) hy hvalid.1
        have dn := ih no 11
          (encodeCode is ++ stop :: rest) (.inr (.inl rfl)) hn hvalid.2
        rcases hs with rfl | rfl | rfl <;>
          simp [encodeInstr, List.append_assoc, decodeBlock, dy, dn, recurse ht']

      | memoryCell second body =>
        have hvalid : codeValid body := by simpa [instrValid] using hi
        have hsize : 1 ≤ (memoryCellTail second).length := by cases second <;> decide
        have hbody : (encodeCode body).length < fuel := by
          simp [encodeInstr] at hf
          omega
        have hrest : (encodeCode is).length < fuel := by
          simp [encodeInstr] at hf
          omega
        have hread := ih body 54 (memoryCellTail second ++ (encodeCode is ++ stop :: rest))
          (.inr (.inr rfl)) hbody hvalid
        have htail := strip_bytes_prefix (memoryCellTail second) (encodeCode is ++ stop :: rest)
        rcases hs with rfl | rfl | rfl <;>
          simp [encodeInstr, List.append_assoc, decodeBlock, cell_header_roundtrip, hread, htail,
            recurse hrest]

def decodeUntilEnd (bytes : List Nat) : Option (List Instr) := do
  let (is, []) ← decodeBlock 11 (bytes.length + 1) bytes | none
  some is

theorem decode_stream_roundtrip (is : List Instr) (h : codeValid is) :
    decodeUntilEnd (encodeCode is ++ [11]) = some is := by
  have hr := decode_block_roundtrip is 11 ((encodeCode is ++ [11]).length + 1) []
    (.inr (.inl rfl)) (by simp; omega) h
  unfold decodeUntilEnd
  rw [hr]
  rfl

theorem decoded_compilation_correct (e : Expr) (x y : Nat) (h : validLiterals e) :
    (do
      let is ← decodeUntilEnd (encodeCode (compile e) ++ [11])
      run x y is []) = some [eval x y e] := by
  simp [decode_stream_roundtrip _ (compiled_valid e h), compile_closed]

-- Decode unsigned section lengths from the actual binary.
def readULEB : Nat → Nat → List Nat → Option (Nat × List Nat)
  | 0, _, _ => none
  | fuel+1, shift, b :: rest =>
    if b ≥ 256 then none else
    let v := (b % 128) * 2^shift
    if b < 128 then some (v, rest) else do
      let (n, tail) ← readULEB fuel (shift+7) rest
      some (v+n, tail)
  | _, _, [] => none

def readCanonicalLength (bytes : List Nat) : Option (Nat × List Nat) := do
  let (size, tail) ← readULEB 5 0 bytes
  if size < modulus ∧ bytes = unsigned size ++ tail then some (size, tail)
  else none

-- Deliberately strict canonical module subset: one known signature/export,
-- no imports, no locals, no other sections. Full official Wasm parser open.
def modulePrefix : List Nat :=
  [0,97,115,109,1,0,0,0] ++
  wasmSection 1 [1,96,2,127,127,1,127] ++
  wasmSection 3 [1,0] ++ wasmSection 7 [1,4,99,97,108,99,0,0] ++ [10]

def decodeFramedModule (bytes : List Nat) : Option (List Instr) := do
  if bytes.take modulePrefix.length != modulePrefix then none else
    let (size, payload) ← readCanonicalLength (bytes.drop modulePrefix.length)
    if size != payload.length then none else
      match payload with
      | 1 :: tail =>
        let (bodySize, body) ← readCanonicalLength tail
        if bodySize != body.length then none else
          match body with
          | 0 :: instructions => decodeUntilEnd instructions
          | _ => none
      | _ => none

-- A branch arm starts at its own operand-stack boundary and must
-- supply exactly one i32 result. Validate both arms before execution.
def stackEffectWith (locals calls : Nat) (memory : Bool) : List Instr → Nat → Option Nat
  | [], height => some height
  | .x :: rest, height | .y :: rest, height | .lit _ :: rest, height =>
    stackEffectWith locals calls memory rest (height+1)
  | .add :: rest, height+2 | .mul :: rest, height+2
  | .eq :: rest, height+2 | .lt :: rest, height+2 => stackEffectWith locals calls memory rest (height+1)
  | .localGet index :: rest, height =>
    if 2 ≤ index ∧ index < locals+2 then stackEffectWith locals calls memory rest (height+1) else none
  | .localSet index :: rest, height+1 =>
    if 2 ≤ index ∧ index < locals+2 then stackEffectWith locals calls memory rest height else none
  | .call index :: rest, height+2 =>
    if index < calls then stackEffectWith locals calls memory rest (height+1) else none
  | .branch yes no :: rest, height+1 =>
    if stackEffectWith locals calls memory yes 0 = some 1 ∧ stackEffectWith locals calls memory no 0 = some 1 then
      stackEffectWith locals calls memory rest (height+1)
    else none
  | .memoryCell _ body :: rest, height =>
    if memory ∧ stackEffectWith locals calls memory body 0 = some 1 then
      stackEffectWith locals calls memory rest (height+1)
    else none
  | [.trap], _ => if memory then some 1 else none
  | _, _ => none
termination_by code _ => sizeOf code
decreasing_by all_goals simp_wf <;> omega

theorem compiled_stack_effect_with (locals calls : Nat) (memory : Bool) (e : Expr) (tail : List Instr) (height : Nat) :
    stackEffectWith locals calls memory (compile e ++ tail) height = stackEffectWith locals calls memory tail (height+1) := by
  induction e generalizing tail height with
  | x | y | lit _ | bool _ => simp [compile, stackEffectWith]
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    simp [compile, List.append_assoc, ia, ib, stackEffectWith, Nat.succ_eq_add_one]
  | ite c a b ic ia ib =>
    have yes : stackEffectWith locals calls memory (compile a) 0 = some 1 := by simpa [stackEffectWith] using ia [] 0
    have no : stackEffectWith locals calls memory (compile b) 0 = some 1 := by simpa [stackEffectWith] using ib [] 0
    simp [compile, List.append_assoc, ic, stackEffectWith, yes, no]

def stackEffect : List Instr → Nat → Option Nat := stackEffectWith 0 0 false

theorem compiled_stack_effect (e : Expr) (tail : List Instr) (height : Nat) :
    stackEffect (compile e ++ tail) height = stackEffect tail (height+1) :=
  compiled_stack_effect_with 0 0 false e tail height

def decodeModule (bytes : List Nat) : Option (List Instr) := do
  let code ← decodeFramedModule bytes
  if stackEffect code 0 = some 1 then some code else none

#print axioms decode_literal
#print axioms decode_block_roundtrip
#print axioms decode_stream_roundtrip
#print axioms decoded_compilation_correct
end Canonical
