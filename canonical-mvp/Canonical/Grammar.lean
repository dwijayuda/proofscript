import Lean

namespace Canonical

-- Typed tokens retain punctuation, numeric values and operator identity.
inductive Token where
  | x | y | lit | add | mul | eq | lt | ite | lp | rp | comma | num (n : Nat)
  deriving Repr, BEq, DecidableEq

-- Defined here so the actual source parser uses the proved grammar.
inductive Expr where
  | x | y
  | lit (n : Nat)
  | add (a b : Expr)
  | mul (a b : Expr)
  | eq (a b : Expr)
  | lt (a b : Expr)
  | bool (b : Bool)
  | ite (condition yes no : Expr)
  deriving Repr, BEq, DecidableEq

def modulus : Nat := 4294967296

def depth : Expr → Nat
  | .x | .y | .lit _ | .bool _ => 1
  | .add a b | .mul a b | .eq a b | .lt a b => max (depth a) (depth b) + 1
  | .ite c a b => max (depth c) (max (depth a) (depth b)) + 1

def validLiterals : Expr → Prop
  | .x | .y | .bool _ => True
  | .lit n => n < modulus
  | .add a b | .mul a b | .eq a b | .lt a b => validLiterals a ∧ validLiterals b
  | .ite c a b => validLiterals c ∧ validLiterals a ∧ validLiterals b

inductive Ty where
  | word | bool
  deriving Repr, BEq, DecidableEq

def infer : Expr → Option Ty
  | .x | .y => some .word
  | .lit n => if n < modulus then some .word else none
  | .bool _ => some .bool
  | .add a b | .mul a b =>
    if infer a = some .word ∧ infer b = some .word then some .word else none
  | .eq a b | .lt a b =>
    if infer a = some .word ∧ infer b = some .word then some .bool else none
  | .ite c a b => do
    let t ← infer a
    if infer c = some .bool ∧ infer b = some t then some t else none

theorem infer_binary_operands (a b : Expr) (result ty : Ty)
    (h : (if infer a = some .word ∧ infer b = some .word then some result else none) =
        some ty) :
    infer a = some .word ∧ infer b = some .word ∧ result = ty := by
  split at h
  next hab =>
    exact ⟨hab.1, hab.2, Option.some.inj h⟩
  next => contradiction

theorem infer_ite_operands (c a b : Expr) (ty : Ty)
    (h : infer (.ite c a b) = some ty) :
    infer c = some .bool ∧ infer a = some ty ∧ infer b = some ty := by
  cases ha : infer a with
  | none => simp [infer, ha] at h
  | some t =>
    simp [infer, ha] at h
    obtain ⟨⟨hc, hb⟩, rfl⟩ := h
    exact ⟨hc, rfl, hb⟩

theorem inferred_literals_valid (e : Expr) (ty : Ty) (h : infer e = some ty) :
    validLiterals e := by
  induction e generalizing ty with
  | x | y | bool _ => trivial
  | lit n =>
    simp only [infer] at h
    split at h
    · assumption
    · contradiction
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    have ⟨ha, hb, _⟩ := infer_binary_operands a b _ ty h
    exact ⟨ia .word ha, ib .word hb⟩
  | ite c a b ic ia ib =>
    have ⟨hc, ha, hb⟩ := infer_ite_operands c a b ty h
    exact ⟨ic .bool hc, ia ty ha, ib ty hb⟩

def printTokens : Expr → List Token
  | .x => [.x]
  | .y => [.y]
  | .lit n => [.lit, .lp, .num n, .rp]
  | .add a b => [.add, .lp] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]
  | .mul a b => [.mul, .lp] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]

  | .eq a b => [.eq, .lp] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]
  | .lt a b => [.lt, .lp] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]
  | .bool false => [.num 0]
  | .bool true => [.num 1]
  | .ite c a b =>
    [.ite, .lp] ++ printTokens c ++ [.comma] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]

def parseTokens : Nat → List Token → Option (Expr × List Token)
  | 0, _ => none
  | fuel+1, ts =>
    match ts with
    | .x :: rest => some (.x, rest)
    | .y :: rest => some (.y, rest)
    | .lit :: .lp :: .num n :: .rp :: rest =>
      if n < modulus then some (.lit n, rest) else none
    | .num 0 :: rest => some (.bool false, rest)
    | .num 1 :: rest => some (.bool true, rest)
    | op :: .lp :: rest => do
      let (a, .comma :: rest) ← parseTokens fuel rest | none
      let (b, rest) ← parseTokens fuel rest
      match op, rest with
      | .add, .rp :: tail => some (.add a b, tail)
      | .mul, .rp :: tail => some (.mul a b, tail)
      | .eq, .rp :: tail => some (.eq a b, tail)
      | .lt, .rp :: tail => some (.lt a b, tail)
      | .ite, .comma :: rest =>
        let (c, .rp :: tail) ← parseTokens fuel rest | none
        some (.ite a b c, tail)
      | _, _ => none
    | _ => none

theorem token_roundtrip (e : Expr) (fuel : Nat) (rest : List Token)
    (h : depth e ≤ fuel) (v : validLiterals e) :
    parseTokens fuel (printTokens e ++ rest) = some (e, rest) := by
  induction e generalizing fuel rest with
  | x => cases fuel with
    | zero => simp [depth] at h
    | succ n => simp [printTokens, parseTokens]
  | y => cases fuel with
    | zero => simp [depth] at h
    | succ n => simp [printTokens, parseTokens]
  | lit n => cases fuel with
    | zero => simp [depth] at h
    | succ f => simpa [printTokens, parseTokens, validLiterals] using v
  | bool b =>
    cases fuel with
    | zero => simp [depth] at h
    | succ f => cases b <;> simp [printTokens, parseTokens]
  | add a b iha ihb | mul a b iha ihb | eq a b iha ihb | lt a b iha ihb =>
    cases fuel with
    | zero => simp [depth] at h
    | succ f =>
      have ha : depth a ≤ f := by simp [depth] at h; omega
      have hb : depth b ≤ f := by simp [depth] at h; omega
      simp [printTokens, List.append_assoc, parseTokens, iha f _ ha v.1, ihb f _ hb v.2]
  | ite c a b ihc iha ihb =>
    cases fuel with
    | zero => simp [depth] at h
    | succ f =>
      have hc : depth c ≤ f := by simp [depth] at h; omega
      have ha : depth a ≤ f := by simp [depth] at h; omega
      have hb : depth b ≤ f := by simp [depth] at h; omega
      simp [printTokens, List.append_assoc, parseTokens,
        ihc f _ hc v.1, iha f _ ha v.2.1, ihb f _ hb v.2.2]

-- The string lexer is separate. Its full correspondence is still open.
def lexToken : String → Option Token
  | "x" => some .x
  | "y" => some .y
  | "lit" => some .lit
  | "add" => some .add
  | "mul" => some .mul
  | "eqw" => some .eq
  | "ltw" => some .lt
  | "ite" => some .ite
  | "(" => some .lp
  | ")" => some .rp
  | "," => some .comma
  | s => s.toNat?.map Token.num

#print axioms token_roundtrip
#print axioms inferred_literals_valid
end Canonical
