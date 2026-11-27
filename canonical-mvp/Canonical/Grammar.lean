import Lean

namespace Canonical

-- Typed tokens retain punctuation, numeric values and operator identity.
inductive Token where
  | x | y | lit | add | mul | lp | rp | comma | num (n : Nat)
  deriving Repr, BEq, DecidableEq

-- Defined here so the actual source parser uses the proved grammar.
inductive Expr where
  | x | y
  | lit (n : Nat)
  | add (a b : Expr)
  | mul (a b : Expr)
  deriving Repr, BEq, DecidableEq

def modulus : Nat := 4294967296

def depth : Expr → Nat
  | .x | .y | .lit _ => 1
  | .add a b | .mul a b => max (depth a) (depth b) + 1

def validLiterals : Expr → Prop
  | .x | .y => True
  | .lit n => n < modulus
  | .add a b | .mul a b => validLiterals a ∧ validLiterals b

def printTokens : Expr → List Token
  | .x => [.x]
  | .y => [.y]
  | .lit n => [.lit, .lp, .num n, .rp]
  | .add a b => [.add, .lp] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]
  | .mul a b => [.mul, .lp] ++ printTokens a ++ [.comma] ++ printTokens b ++ [.rp]

def parseTokens : Nat → List Token → Option (Expr × List Token)
  | 0, _ => none
  | fuel+1, ts =>
    match ts with
    | .x :: rest => some (.x, rest)
    | .y :: rest => some (.y, rest)
    | .lit :: .lp :: .num n :: .rp :: rest =>
      if n < modulus then some (.lit n, rest) else none
    | .add :: .lp :: rest => do
      let (a, rest) ← parseTokens fuel rest
      match rest with
      | .comma :: rest => do
        let (b, rest) ← parseTokens fuel rest
        match rest with
        | .rp :: rest => some (.add a b, rest)
        | _ => none
      | _ => none
    | .mul :: .lp :: rest => do
      let (a, rest) ← parseTokens fuel rest
      match rest with
      | .comma :: rest => do
        let (b, rest) ← parseTokens fuel rest
        match rest with
        | .rp :: rest => some (.mul a b, rest)
        | _ => none
      | _ => none
    | _ => none

theorem token_roundtrip (e : Expr) (fuel : Nat) (rest : List Token)
    (h : depth e ≤ fuel) (v : validLiterals e) :
    parseTokens fuel (printTokens e ++ rest) = some (e, rest) := by
  induction e generalizing fuel rest with
  | x => cases fuel with
    | zero => simp [depth] at h
    | succ n => rfl
  | y => cases fuel with
    | zero => simp [depth] at h
    | succ n => rfl
  | lit n => cases fuel with
    | zero => simp [depth] at h
    | succ f => simpa [printTokens, parseTokens, validLiterals] using v
  | add a b iha ihb =>
    cases fuel with
    | zero => simp [depth] at h
    | succ f =>
      have ha : depth a ≤ f := by simp [depth] at h; omega
      have hb : depth b ≤ f := by simp [depth] at h; omega
      have va := v.1
      have vb := v.2
      simp [printTokens, List.append_assoc, parseTokens, iha f _ ha va, ihb f _ hb vb]
  | mul a b iha ihb =>
    cases fuel with
    | zero => simp [depth] at h
    | succ f =>
      have ha : depth a ≤ f := by simp [depth] at h; omega
      have hb : depth b ≤ f := by simp [depth] at h; omega
      have va := v.1
      have vb := v.2
      simp [printTokens, List.append_assoc, parseTokens, iha f _ ha va, ihb f _ hb vb]

-- The string lexer is separate. Its full correspondence is still open.
def lexToken : String → Option Token
  | "x" => some .x
  | "y" => some .y
  | "lit" => some .lit
  | "add" => some .add
  | "mul" => some .mul
  | "(" => some .lp
  | ")" => some .rp
  | "," => some .comma
  | s => s.toNat?.map Token.num

#print axioms token_roundtrip
end Canonical
