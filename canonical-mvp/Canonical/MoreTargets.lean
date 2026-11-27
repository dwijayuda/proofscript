import Canonical.Semantics

namespace Canonical

-- TypeScript erases number annotations; runtime operations are the JS subset.
def tsEval := jsEval
theorem ts_model_correct (e : Expr) (x y : Nat) (hx : InRange x) (hy : InRange y) :
    tsEval x y e = eval x y e := js_model_correct e x y hx hy

-- Go uint32 and C uint32 casts implement word arithmetic. The C template
-- widens operands to uint64_t, avoiding narrow-type promotion ambiguity.
def goEval := rustEval
def cEval := rustEval
theorem go_model_correct (e : Expr) (x y : Nat) :
    (goEval (BitVec.ofNat 32 x) (BitVec.ofNat 32 y) e).toNat = eval x y e :=
  rust_model_correct e x y
theorem c_model_correct (e : Expr) (x y : Nat) :
    (cEval (BitVec.ofNat 32 x) (BitVec.ofNat 32 y) e).toNat = eval x y e :=
  rust_model_correct e x y

-- PHP uses a signed representative, so even the largest word product
-- cannot overflow a signed 64-bit host integer. Model the representative
-- independently from the unsigned word operations.
def signedRep (n : Nat) : Int :=
  if n ≥ 2147483648 then (n : Int) - 4294967296 else (n : Int)

theorem php_signed_bounds (n : Nat) (h : InRange n) :
    -2147483648 ≤ signedRep n ∧ signedRep n ≤ 2147483647 := by
  unfold signedRep InRange modulus at *
  split <;> omega

theorem php_signed_residue (n : Nat) (h : InRange n) :
    signedRep n % 4294967296 = (n : Int) := by
  unfold signedRep InRange modulus at *
  split <;> omega

-- Lua 5.4 64-bit integer multiplication wraps modulo 2^64, then masks
-- to 32 bits. Model the low-word operations via the common BitVec model.
def luaEval := rustEval
def phpWordEval := rustEval
theorem lua_model_correct (e : Expr) (x y : Nat) :
    (luaEval (BitVec.ofNat 32 x) (BitVec.ofNat 32 y) e).toNat = eval x y e :=
  rust_model_correct e x y
theorem php_word_model_correct (e : Expr) (x y : Nat) :
    (phpWordEval (BitVec.ofNat 32 x) (BitVec.ofNat 32 y) e).toNat = eval x y e :=
  rust_model_correct e x y

-- The word-level theorems reuse the proven BitVec correspondence rather
-- than claiming a complete new language formalization. Source template to
-- actual runtime semantics remains a separate, explicit open obligation.

#print axioms ts_model_correct
#print axioms go_model_correct
#print axioms c_model_correct
#print axioms php_signed_bounds
#print axioms php_signed_residue
#print axioms lua_model_correct
#print axioms php_word_model_correct

end Canonical
