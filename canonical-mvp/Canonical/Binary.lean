import Canonical.Semantics

namespace Canonical

-- Independent decoder for the canonical five-byte signed LEB32 fragment.
-- Result is a word bit pattern, not a signed host integer.
def decodePadded (a b c d e : Nat) : Option Nat :=
  if 128 ≤ a && a < 256 && 128 ≤ b && b < 256 &&
     128 ≤ c && c < 256 && 128 ≤ d && d < 256 &&
     (e < 8 || (120 ≤ e && e < 128)) then
    some (a % 128 + 128 * (b % 128) + 16384 * (c % 128) +
      2097152 * (d % 128) + 268435456 * (e % 16))
  else none

def decodeOne : List Nat → Option (Instr × List Nat)
  | 32 :: 0 :: rest => some (.x, rest)
  | 32 :: 1 :: rest => some (.y, rest)
  | 65 :: a :: b :: c :: d :: e :: rest => do
    let n ← decodePadded a b c d e
    some (.lit n, rest)
  | 106 :: rest => some (.add, rest)
  | 108 :: rest => some (.mul, rest)
  | _ => none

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
  simp only [encodeInstr, sleb32, hn, hm, List.cons_append, List.nil_append, decodeOne]
  rw [hp]
  rfl

def instrValid : Instr → Prop
  | .lit n => n < modulus
  | _ => True

theorem decode_one_roundtrip (i : Instr) (rest : List Nat) (h : instrValid i) :
    decodeOne (encodeInstr i ++ rest) = some (i, rest) := by
  cases i with
  | x => rfl
  | y => rfl
  | add => rfl
  | mul => rfl
  | lit n => exact decode_literal n h rest

-- Count-directed decoder: exact instruction count is an explicit parameter
-- in the proof, not derived by trusting source metadata in the runtime CLI.
def decodeN : Nat → List Nat → Option (List Instr × List Nat)
  | 0, bytes => some ([], bytes)
  | n+1, bytes => do
    let (i, rest) ← decodeOne bytes
    let (is, tail) ← decodeN n rest
    some (i :: is, tail)

theorem decode_stream_roundtrip (is : List Instr) (rest : List Nat)
    (h : ∀ i ∈ is, instrValid i) :
    decodeN is.length (is.flatMap encodeInstr ++ rest) = some (is, rest) := by
  induction is generalizing rest with
  | nil => rfl
  | cons i is ih =>
    have hi : instrValid i := h i (by simp)
    have ht : ∀ j ∈ is, instrValid j := by
      intro j hj
      exact h j (by simp [hj])
    have hr := ih rest ht
    simp [List.flatMap] at hr
    simp [List.flatMap, List.append_assoc, decodeN, decode_one_roundtrip i _ hi, hr]

theorem compiled_valid (e : Expr) (h : validLiterals e) :
    ∀ i ∈ compile e, instrValid i := by
  induction e with
  | x => simp [compile, instrValid]
  | y => simp [compile, instrValid]
  | lit n => simpa [compile, instrValid, validLiterals] using h
  | add a b ia ib =>
    intro i hi
    simp only [compile, List.mem_append, List.mem_cons, List.not_mem_nil, or_false] at hi
    rcases hi with (ha | hb) | hc
    · exact ia h.1 i ha
    · exact ib h.2 i hb
    · subst i; trivial
  | mul a b ia ib =>
    intro i hi
    simp only [compile, List.mem_append, List.mem_cons, List.not_mem_nil, or_false] at hi
    rcases hi with (ha | hb) | hc
    · exact ia h.1 i ha
    · exact ib h.2 i hb
    · subst i; trivial

theorem decoded_compilation_correct (e : Expr) (x y : Nat) (h : validLiterals e) :
    (do
      let (is, rest) ← decodeN (compile e).length ((compile e).flatMap encodeInstr)
      if rest.isEmpty then run x y is [] else none) = some [eval x y e] := by
  have hr := decode_stream_roundtrip (compile e) [] (compiled_valid e h)
  simp only [List.append_nil] at hr
  simp [hr, compile_closed]

-- Runtime decoding uses the end marker and byte-length fuel, not an
-- expected instruction count or original expression.
def decodeUntilEnd : Nat → List Nat → Option (List Instr)
  | 0, _ => none
  | fuel+1, bytes =>
    match bytes with
    | [11] => some []
    | _ => do
      let (i, rest) ← decodeOne bytes
      let is ← decodeUntilEnd fuel rest
      some (i :: is)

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

-- Deliberately strict canonical module subset: one known signature/export,
-- no imports, no locals, no other sections. Full official Wasm parser open.
def modulePrefix : List Nat :=
  [0,97,115,109,1,0,0,0] ++
  wasmSection 1 [1,96,2,127,127,1,127] ++
  wasmSection 3 [1,0] ++ wasmSection 7 [1,4,99,97,108,99,0,0] ++ [10]

def decodeModule (bytes : List Nat) : Option (List Instr) := do
  if bytes.take modulePrefix.length != modulePrefix then none else
    let (size, payload) ← readULEB 5 0 (bytes.drop modulePrefix.length)
    if size != payload.length then none else
      match payload with
      | 1 :: tail =>
        let (bodySize, body) ← readULEB 5 0 tail
        if bodySize != body.length then none else
          match body with
          | 0 :: instructions => decodeUntilEnd (instructions.length+1) instructions
          | _ => none
      | _ => none

#print axioms decode_literal
#print axioms decode_stream_roundtrip
#print axioms decoded_compilation_correct
end Canonical
