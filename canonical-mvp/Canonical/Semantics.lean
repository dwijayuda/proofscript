import Canonical

namespace Canonical

-- The target models below are independently defined operational models of
-- the small arithmetic helper vocabulary, not semantics of full languages.
-- They share Expr as an AST for the exact accepted templates.

def InRange (n : Nat) : Prop := n < modulus

def LiteralRange : Expr → Prop
  | .x | .y => True
  | .lit n => InRange n
  | .add a b | .mul a b => LiteralRange a ∧ LiteralRange b

-- Python: arbitrary-precision nonnegative integer operations followed by %.
-- Raw arguments are not silently normalized; the theorem requires uint32 inputs.
def pythonEval (x y : Nat) : Expr → Nat
  | .x => x
  | .y => y
  | .lit n => n % 4294967296
  | .add a b => (pythonEval x y a + pythonEval x y b) % 4294967296
  | .mul a b => (pythonEval x y a * pythonEval x y b) % 4294967296

theorem python_model_correct (e : Expr) (x y : Nat)
    (hx : InRange x) (hy : InRange y) :
    pythonEval x y e = eval x y e := by
  induction e with
  | x => exact (Nat.mod_eq_of_lt hx).symm
  | y => exact (Nat.mod_eq_of_lt hy).symm
  | lit n => rfl
  | add a b iha ihb => simp [pythonEval, eval, modulus, iha, ihb]
  | mul a b iha ihb => simp [pythonEval, eval, modulus, iha, ihb]

-- Rust: word operations on BitVec 32 model wrapping_add and wrapping_mul.
def rustEval (x y : BitVec 32) : Expr → BitVec 32
  | .x => x
  | .y => y
  | .lit n => BitVec.ofNat 32 n
  | .add a b => rustEval x y a + rustEval x y b
  | .mul a b => rustEval x y a * rustEval x y b

theorem rust_model_correct (e : Expr) (x y : Nat) :
    (rustEval (BitVec.ofNat 32 x) (BitVec.ofNat 32 y) e).toNat =
      eval x y e := by
  induction e with
  | x => simp [rustEval, eval, modulus]
  | y => simp [rustEval, eval, modulus]
  | lit n => simp [rustEval, eval, modulus]
  | add a b iha ihb => simp [rustEval, eval, modulus, BitVec.toNat_add, iha, ihb]
  | mul a b iha ihb => simp [rustEval, eval, modulus, BitVec.toNat_mul, iha, ihb]

-- JS: unsigned conversion of an exact integer; Math.imul followed by >>> 0
-- is modeled as the low 32 bits of the product. This is NOT a mechanization
-- of IEEE 754 or the full ECMAScript specification.
def jsUnsigned (n : Nat) : Nat := n % 4294967296

def jsImul (a b : Nat) : Nat :=
  ((BitVec.ofNat 32 a) * (BitVec.ofNat 32 b)).toNat

def jsEval (x y : Nat) : Expr → Nat
  | .x => x
  | .y => y
  | .lit n => jsUnsigned n
  | .add a b => jsUnsigned (jsEval x y a + jsEval x y b)
  | .mul a b => jsImul (jsEval x y a) (jsEval x y b)

theorem eval_in_range (e : Expr) (x y : Nat) : InRange (eval x y e) := by
  cases e <;> exact Nat.mod_lt _ (by decide)

-- All input and intermediate word values are bounded, so binary64 addition
-- is within the exact integer range; the IEEE 754 correspondence is assumed.
theorem js_add_exact_range (a b : Nat) (ha : InRange a) (hb : InRange b) :
    a + b < 9007199254740992 := by
  unfold InRange modulus at ha hb
  omega

theorem js_imul_model_correct (a b : Nat) (ha : InRange a) (hb : InRange b) :
    jsImul a b = (a * b) % modulus := by
  have ha' : a < 2^32 := ha
  have hb' : b < 2^32 := hb
  simp [jsImul, BitVec.toNat_mul, Nat.mod_eq_of_lt ha', Nat.mod_eq_of_lt hb', modulus]

theorem js_model_correct (e : Expr) (x y : Nat)
    (hx : InRange x) (hy : InRange y) :
    jsEval x y e = eval x y e := by
  induction e with
  | x => exact (Nat.mod_eq_of_lt hx).symm
  | y => exact (Nat.mod_eq_of_lt hy).symm
  | lit n => rfl
  | add a b iha ihb => simp [jsEval, jsUnsigned, eval, modulus, iha, ihb]
  | mul a b iha ihb =>
    simp only [jsEval, eval, iha, ihb]
    exact js_imul_model_correct _ _ (eval_in_range a x y) (eval_in_range b x y)

-- A reconstructed expression now has both a canonical byte witness and
-- model-level execution correspondence. No claim about native runtimes.
theorem accepted_python_model (s : String) (e : Expr) (x y : Nat)
    (h : reconstruct .python s = some e) (hx : InRange x) (hy : InRange y) :
    emit .python e = s ∧ pythonEval x y e = eval x y e ∧
    (reconstruct .python s).map wasm = some (wasm e) :=
  ⟨accepted_source_is_canonical .python s e h, python_model_correct e x y hx hy,
    canonical_identity .python s e h⟩

#print axioms python_model_correct
#print axioms rust_model_correct
#print axioms js_model_correct
#print axioms js_add_exact_range
#print axioms accepted_python_model

end Canonical
