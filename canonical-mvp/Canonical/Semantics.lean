import Canonical

namespace Canonical

-- The target models below are independently defined operational models of
-- the small arithmetic helper vocabulary, not semantics of full languages.
-- They share Expr as an AST for the exact accepted templates.

def InRange (n : Nat) : Prop := n < modulus

-- Python: arbitrary-precision nonnegative integer operations followed by %.
-- Raw arguments are not silently normalized; the theorem requires uint32 inputs.
def pythonEval (x y : Nat) : Expr → Nat
  | .x => x
  | .y => y
  | .lit n => n % 4294967296
  | .add a b => (pythonEval x y a + pythonEval x y b) % 4294967296
  | .mul a b => (pythonEval x y a * pythonEval x y b) % 4294967296
  | .eq a b => bit (pythonEval x y a == pythonEval x y b)
  | .lt a b => bit (pythonEval x y a < pythonEval x y b)
  | .bool b => bit b
  | .ite c a b => if pythonEval x y c != 0 then pythonEval x y a else pythonEval x y b

theorem python_model_correct (e : Expr) (x y : Nat)
    (hx : InRange x) (hy : InRange y) :
    pythonEval x y e = eval x y e := by
  induction e with
  | x => exact (Nat.mod_eq_of_lt hx).symm
  | y => exact (Nat.mod_eq_of_lt hy).symm
  | lit n => rfl
  | add a b iha ihb => simp [pythonEval, eval, modulus, iha, ihb]
  | mul a b iha ihb | eq a b iha ihb | lt a b iha ihb =>
    simp [pythonEval, eval, modulus, iha, ihb]
  | bool b => rfl
  | ite c a b ihc iha ihb => simp [pythonEval, eval, ihc, iha, ihb]

-- Rust: word operations on BitVec 32 model wrapping_add and wrapping_mul.
def rustEval (x y : BitVec 32) : Expr → BitVec 32
  | .x => x
  | .y => y
  | .lit n => BitVec.ofNat 32 n
  | .add a b => rustEval x y a + rustEval x y b
  | .mul a b => rustEval x y a * rustEval x y b
  | .eq a b => BitVec.ofNat 32 (bit (rustEval x y a == rustEval x y b))
  | .lt a b => BitVec.ofNat 32 (bit ((rustEval x y a).toNat < (rustEval x y b).toNat))
  | .bool b => BitVec.ofNat 32 (bit b)
  | .ite c a b => if (rustEval x y c).toNat != 0 then rustEval x y a else rustEval x y b

theorem bit_in_range (b : Bool) : bit b < modulus := by cases b <;> decide

theorem inferred_boolean_bit (e : Expr) (x y : Nat) (h : infer e = some .bool) :
    eval x y e < 2 := by
  induction e with
  | x | y => contradiction
  | lit n =>
    simp only [infer] at h
    split at h <;> contradiction
  | add a b ihA ihB | mul a b ihA ihB =>
    have ⟨_, _, heq⟩ := infer_binary_operands a b .word .bool h
    contradiction
  | eq a b ihA ihB =>
    simp only [eval]
    cases eval x y a == eval x y b <;> decide
  | lt a b ihA ihB =>
    simp only [eval]
    cases decide (eval x y a < eval x y b) <;> decide
  | bool b => cases b <;> simp [eval, bit]
  | ite c a b ihC ihA ihB =>
    have ⟨_, ha, hb⟩ := infer_ite_operands c a b .bool h
    simp only [eval]
    split
    · exact ihA ha
    · exact ihB hb

theorem word_eq_toNat (a b : BitVec 32) : (a == b) = (a.toNat == b.toNat) := by
  apply Bool.eq_iff_iff.mpr
  simp only [beq_iff_eq]
  exact ⟨congrArg BitVec.toNat, BitVec.eq_of_toNat_eq⟩

theorem rust_model_correct (e : Expr) (x y : Nat) :
    (rustEval (BitVec.ofNat 32 x) (BitVec.ofNat 32 y) e).toNat =
      eval x y e := by
  induction e with
  | x => simp [rustEval, eval, modulus]
  | y => simp [rustEval, eval, modulus]
  | lit n => simp [rustEval, eval, modulus]
  | add a b iha ihb => simp [rustEval, eval, modulus, BitVec.toNat_add, iha, ihb]
  | mul a b iha ihb => simp [rustEval, eval, modulus, BitVec.toNat_mul, iha, ihb]
  | eq a b iha ihb =>
    simp only [rustEval, eval, word_eq_toNat, iha, ihb, BitVec.toNat_ofNat]
    exact Nat.mod_eq_of_lt (bit_in_range _)
  | lt a b iha ihb =>
    simp only [rustEval, eval, iha, ihb, BitVec.toNat_ofNat]
    exact Nat.mod_eq_of_lt (bit_in_range _)
  | bool b => exact Nat.mod_eq_of_lt (bit_in_range b)
  | ite c a b ihc iha ihb =>
    simp only [rustEval, eval, ihc]
    split <;> assumption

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
  | .eq a b => bit (jsEval x y a == jsEval x y b)
  | .lt a b => bit (jsEval x y a < jsEval x y b)
  | .bool b => bit b
  | .ite c a b => if jsEval x y c != 0 then jsEval x y a else jsEval x y b

theorem eval_in_range (e : Expr) (x y : Nat) : InRange (eval x y e) := by
  induction e with
  | x | y | lit _ | add _ _ _ _ | mul _ _ _ _ => exact Nat.mod_lt _ (by decide)
  | bool _ | eq _ _ _ _ | lt _ _ _ _ => exact bit_in_range _
  | ite c a b ihc iha ihb =>
    simp only [eval]
    split <;> assumption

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
  | eq a b iha ihb | lt a b iha ihb => simp [jsEval, eval, iha, ihb]
  | bool b => rfl
  | ite c a b ihc iha ihb => simp [jsEval, eval, ihc, iha, ihb]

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
#print axioms inferred_boolean_bit

end Canonical
