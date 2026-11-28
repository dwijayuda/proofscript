import Canonical.MoreTargets

namespace Canonical.NativePrimitives

-- Integer cases of ECMAScript ToUint32 and Math.imul. The modeled Number
-- values are exact nonnegative integers. For binary64 addition we check
-- representability of the mathematical sum before applying ToUint32.
def toUint32 (value : Int) : Nat :=
  (value % (modulus : Int)).toNat

theorem unsigned_nat (n : Nat) : toUint32 (n : Int) = n % modulus := by
  rw [toUint32, ← Int.ofNat_emod]
  rfl

def numberInteger (value : Nat) : Option Nat :=
  if value < 2^53 then some value else none

def jsAdd (a b : Nat) : Option Nat := do
  let exact ← numberInteger (a+b)
  some (toUint32 (exact : Int))

def imulSigned (a b : Nat) : Int :=
  signedRep ((toUint32 (a : Int) * toUint32 (b : Int)) % modulus)

def jsMul (a b : Nat) : Option Nat :=
  some (toUint32 (imulSigned a b))

def jsLiteral (n : Nat) : Option Nat := do
  let exact ← numberInteger n
  some (toUint32 (exact : Int))

theorem js_literal (n : Nat) (h : n < modulus) :
    jsLiteral n = some (n % modulus) := by
  have hn : n < 2^53 := by unfold modulus at h; omega
  simp [jsLiteral, numberInteger, unsigned_nat, hn]

theorem js_add (a b : Nat) (ha : a < modulus) (hb : b < modulus) :
    jsAdd a b = some ((a+b) % modulus) := by
  have hexact : a+b < 2^53 := js_add_exact_range a b ha hb
  simp [jsAdd, numberInteger, unsigned_nat, hexact]

theorem js_mul (a b : Nat) (ha : a < modulus) (hb : b < modulus) :
    jsMul a b = some ((a*b) % modulus) := by
  have fits : (a*b) % modulus < modulus := Nat.mod_lt _ (by decide)
  simp only [jsMul, imulSigned, unsigned_nat, Nat.mod_eq_of_lt ha, Nat.mod_eq_of_lt hb]
  have hmask := php_signed_residue (a*b % modulus) fits
  change some ((signedRep (a*b % modulus) % (modulus : Int)).toNat) = _
  exact congrArg (fun value : Int => some value.toNat) hmask

-- Integer path of Zend long arithmetic. A result outside the signed
-- 64-bit range would take a different path, which this model rejects.
def long64 (n : Int) : Prop := -9223372036854775808 ≤ n ∧ n ≤ 9223372036854775807

def phpLong (n : Int) : Option Int :=
  if -9223372036854775808 ≤ n ∧ n ≤ 9223372036854775807 then some n else none

def phpMask (n : Int) : Nat :=
  ((BitVec.ofInt 64 n) &&& (BitVec.ofNat 64 4294967295)).toNat

theorem low_mask (n : Int) : phpMask n = toUint32 n := by
  have divisor : (4294967296 : Int) ∣ 2^64 := by exact ⟨4294967296, rfl⟩
  have positive : 0 ≤ n % (2^64 : Int) := Int.emod_nonneg _ (by decide)
  have residue : (((n % (2^64 : Int)).toNat % modulus : Nat) : Int) = n % (modulus : Int) := by
    rw [Int.ofNat_emod, Int.toNat_of_nonneg positive]
    exact Int.emod_emod_of_dvd n divisor
  have hmask : phpMask n = (n % (2^64 : Int)).toNat % modulus := by
    simp only [phpMask, BitVec.toNat_and, BitVec.toNat_ofInt, BitVec.toNat_ofNat]
    change (n % (2^64 : Int)).toNat &&& (2^32-1) = _
    rw [Nat.and_two_pow_sub_one_eq_mod]
    rfl
  rw [hmask, toUint32, ← residue]
  rfl

theorem signed_product_fits (a b : Nat) (ha : a < modulus) (hb : b < modulus) :
    long64 (signedRep a * signedRep b) := by
  obtain ⟨haLo, haHi⟩ := php_signed_bounds a ha
  obtain ⟨hbLo, hbHi⟩ := php_signed_bounds b hb
  have aa : (signedRep a).natAbs ≤ 2147483648 := by omega
  have ab : (signedRep b).natAbs ≤ 2147483648 := by omega
  have hm : (signedRep a * signedRep b).natAbs ≤ 2147483648 * 2147483648 := by
    rw [Int.natAbs_mul]
    exact Nat.mul_le_mul aa ab
  unfold long64
  omega

def phpLiteral (n : Nat) : Option Nat :=
  phpMask <$> phpLong (n : Int)

def phpAdd (a b : Nat) : Option Nat :=
  phpMask <$> phpLong ((a : Int) + (b : Int))

def phpMul (a b : Nat) : Option Nat :=
  phpMask <$> phpLong (signedRep a * signedRep b)

theorem php_literal (n : Nat) (h : n < modulus) :
    phpLiteral n = some (n % modulus) := by
  have fits : long64 (n : Int) := by unfold modulus at h; unfold long64; omega
  simp [phpLiteral, phpLong, low_mask, unsigned_nat, fits.1, fits.2]

theorem php_add (a b : Nat) (ha : a < modulus) (hb : b < modulus) :
    phpAdd a b = some ((a+b) % modulus) := by
  have fits : long64 ((a : Int) + (b : Int)) := by
    unfold modulus at ha hb; unfold long64; omega
  have unrounded : toUint32 ((a : Int) + (b : Int)) = (a+b) % modulus := by
    rw [← Int.natCast_add, unsigned_nat]
  simp [phpAdd, phpLong, low_mask, unrounded, fits.1, fits.2]

theorem php_mul (a b : Nat) (ha : a < modulus) (hb : b < modulus) :
    phpMul a b = some ((a*b) % modulus) := by
  have fits := signed_product_fits a b ha hb
  have ra : signedRep a % (modulus : Int) = a := php_signed_residue a ha
  have rb : signedRep b % (modulus : Int) = b := php_signed_residue b hb
  have same : (signedRep a * signedRep b) % (modulus : Int) = ((a*b : Nat) : Int) % (modulus : Int) := by
    calc
      _ = (signedRep a % (modulus : Int) * (signedRep b % (modulus : Int))) % (modulus : Int) :=
        Int.mul_emod _ _ _
      _ = _ := by rw [ra, rb, ← Int.natCast_mul]
  have checked : phpLong (signedRep a * signedRep b) = some (signedRep a * signedRep b) := by
    simp [phpLong, fits.1, fits.2]
  rw [phpMul, checked]
  change some (phpMask (signedRep a * signedRep b)) = _
  rw [low_mask]
  change some ((signedRep a * signedRep b % (modulus : Int)).toNat) = _
  rw [same]
  exact congrArg some (unsigned_nat (a*b))

structure Primitives where
  literal : Nat → Option Nat
  add : Nat → Nat → Option Nat
  mul : Nat → Nat → Option Nat

def evaluate (p : Primitives) (x y : Nat) : Expr → Option Nat
  | .x => some x
  | .y => some y
  | .lit n => p.literal n
  | .bool b => some (bit b)
  | .add a b => do p.add (← evaluate p x y a) (← evaluate p x y b)
  | .mul a b => do p.mul (← evaluate p x y a) (← evaluate p x y b)
  | .eq a b => do some (bit ((← evaluate p x y a) == (← evaluate p x y b)))
  | .lt a b => do some (bit ((← evaluate p x y a) < (← evaluate p x y b)))
  | .ite c a b => do
    let test ← evaluate p x y c
    if test ≠ 0 then evaluate p x y a else evaluate p x y b

def js : Primitives := ⟨jsLiteral, jsAdd, jsMul⟩
def php : Primitives := ⟨phpLiteral, phpAdd, phpMul⟩

theorem evaluate_correct (p : Primitives) (e : Expr) (x y : Nat)
    (hx : x < modulus) (hy : y < modulus) (hl : validLiterals e)
    (literal : ∀ n, n < modulus → p.literal n = some (n % modulus))
    (add : ∀ a b, a < modulus → b < modulus → p.add a b = some ((a+b) % modulus))
    (mul : ∀ a b, a < modulus → b < modulus → p.mul a b = some ((a*b) % modulus)) :
    evaluate p x y e = some (eval x y e) := by
  induction e with
  | x => simp [evaluate, eval, Nat.mod_eq_of_lt hx]
  | y => simp [evaluate, eval, Nat.mod_eq_of_lt hy]
  | lit n => exact literal n hl
  | bool _ => rfl
  | add a b ia ib | mul a b ia ib =>
    simp [evaluate, eval, ia hl.1, ib hl.2, add _ _ (eval_in_range a x y) (eval_in_range b x y),
      mul _ _ (eval_in_range a x y) (eval_in_range b x y)]
  | eq a b ia ib | lt a b ia ib => simp [evaluate, eval, ia hl.1, ib hl.2]
  | ite c a b ic ia ib =>
    simp [evaluate, eval, ic hl.1, ia hl.2.1, ib hl.2.2]
    split <;> rfl

theorem accepted_parses (t : Target) (s : String) (e : Expr) (h : reconstruct t s = some e) :
    parseCandidate t s = some e := by
  cases hc : parseCandidate t s with
  | none => simp [reconstruct, hc] at h
  | some p =>
    cases ht : infer p with
    | none => simp [reconstruct, hc, ht] at h
    | some ty =>
      by_cases he : emit t p = s
      · have same : p = e := by simpa [reconstruct, hc, ht, he] using h
        rw [same]
      · simp [reconstruct, hc, ht, he] at h

theorem accepted_js_preserves (s : String) (e : Expr) (x y : Nat)
    (h : reconstruct .js s = some e) (hx : x < modulus) (hy : y < modulus) :
    ((parseCandidate .js s).bind (evaluate js x y)) = some (eval x y e) := by
  obtain ⟨ty, ht⟩ := accepted_source_typechecks .js s e h
  rw [accepted_parses .js s e h]
  exact evaluate_correct js e x y hx hy (inferred_literals_valid e ty ht)
    js_literal js_add js_mul

theorem accepted_php_preserves (s : String) (e : Expr) (x y : Nat)
    (h : reconstruct .php s = some e) (hx : x < modulus) (hy : y < modulus) :
    ((parseCandidate .php s).bind (evaluate php x y)) = some (eval x y e) := by
  obtain ⟨ty, ht⟩ := accepted_source_typechecks .php s e h
  rw [accepted_parses .php s e h]
  exact evaluate_correct php e x y hx hy (inferred_literals_valid e ty ht)
    php_literal php_add php_mul

end Canonical.NativePrimitives
