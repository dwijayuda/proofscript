import ProofScript.Theory.Core

/-! C11 scalar, after type resolution, under the explicit ABI in T5A-RESEARCH.
The C semantics uses bounded mathematical natural values, not Core.eval or
BitVec arithmetic. Only nonnegative int expressions are admitted. No general
C parser, source emitter, memory model or C-to-native theorem. -/
namespace ProofScript.C11

inductive CType where
  | bool
  | sint
  | u32
  | u64
  deriving DecidableEq, Repr

def bound : CType → Nat
  | .bool => 2
  | .sint => 2 ^ 31
  | .u32 => 2 ^ 32
  | .u64 => 2 ^ 64

abbrev Value (t : CType) := Fin (bound t)

theorem bound_positive (t : CType) : 0 < bound t := by
  cases t <;> decide

def wrap (t : CType) (n : Nat) : Value t :=
  ⟨n % bound t, Nat.mod_lt _ (bound_positive t)⟩

def flag (b : Bool) : Nat := if b then 1 else 0

def intFlag (b : Bool) : Value .sint := wrap .sint (flag b)
def boolFlag (b : Bool) : Value .bool := wrap .bool (flag b)

def truth {t : CType} (x : Value t) : Bool := decide (x.val ≠ 0)

-- C11 6.3.1.2, 6.3.1.3: unsigned conversions are reduction modulo
-- the target width; conversion to _Bool is a zero test, NOT truncation.
def castBool {t : CType} (x : Value t) : Value .bool := boolFlag (truth x)
def cast32 {t : CType} (x : Value t) : Value .u32 := wrap .u32 x.val
def cast64 {t : CType} (x : Value t) : Value .u64 := wrap .u64 x.val

-- Fixed ABI: int has 31 value bits; uint32_t is unsigned int;
-- uint64_t is a standard unsigned type of higher rank. Only these
-- already resolved scalar types are included.
def promote : CType → CType
  | .bool => .sint
  | t => t

def commonType (a b : CType) : CType :=
  match promote a, promote b with
  | .u64, _ | _, .u64 => .u64
  | .u32, _ | _, .u32 => .u32
  | _, _ => .sint

def promotedValue {t : CType} (x : Value t) : Value (promote t) :=
  wrap (promote t) x.val

theorem promotion_preserves_value {t : CType} (x : Value t) :
    (promotedValue x).val = x.val := by
  have hx := x.isLt
  cases t <;> simp [promotedValue, wrap, promote, bound] at hx ⊢ <;> omega

theorem common_bool_bool : commonType .bool .bool = .sint := rfl
theorem common_bool_u32 : commonType .bool .u32 = .u32 := rfl
theorem common_int_u32 : commonType .sint .u32 = .u32 := rfl
theorem common_u32_u64 : commonType .u32 .u64 = .u64 := rfl

-- Homogeneous post-conversion unsigned operations (6.2.5, 6.5.6).
def add32 (x y : Value .u32) : Value .u32 := wrap .u32 (x.val + y.val)
def sub32 (x y : Value .u32) : Value .u32 :=
  wrap .u32 (bound .u32 + x.val - y.val)
def add64 (x y : Value .u64) : Value .u64 := wrap .u64 (x.val + y.val)
def sub64 (x y : Value .u64) : Value .u64 :=
  wrap .u64 (bound .u64 + x.val - y.val)

-- Relational/equality and logical-not yield int, never _Bool.
def eq32 (x y : Value .u32) : Value .sint := intFlag (decide (x.val = y.val))
def lt32 (x y : Value .u32) : Value .sint := intFlag (decide (x.val < y.val))
def lnot {t : CType} (x : Value t) : Value .sint := intFlag (!(truth x))

theorem flag_range (b : Bool) : flag b < 2 := by cases b <;> decide

theorem boolFlag_value (b : Bool) : (boolFlag b).val = flag b := by
  cases b <;> rfl

theorem intFlag_value (b : Bool) : (intFlag b).val = flag b := by
  cases b <;> rfl

theorem truth_boolFlag (b : Bool) : truth (boolFlag b) = b := by cases b <;> rfl
theorem truth_intFlag (b : Bool) : truth (intFlag b) = b := by cases b <;> rfl

theorem cast_bool_intFlag (b : Bool) : castBool (intFlag b) = boolFlag b := by
  simp [castBool, truth_intFlag]

theorem widen32_value (x : Value .u32) : (cast64 x).val = x.val := by
  have hx := x.isLt
  change x.val < 2 ^ 32 at hx
  change x.val % (2 ^ 64) = x.val
  apply Nat.mod_eq_of_lt
  omega

theorem narrow_widen32 (x : Value .u32) : cast32 (cast64 x) = x := by
  apply Fin.ext
  change (cast64 x).val % (2 ^ 32) = x.val
  rw [widen32_value]
  exact Nat.mod_eq_of_lt x.isLt

theorem widened_add_agrees (x y : Value .u32) :
    cast32 (add64 (cast64 x) (cast64 y)) = add32 x y := by
  apply Fin.ext
  have hx := x.isLt
  have hy := y.isLt
  change x.val < 2 ^ 32 at hx
  change y.val < 2 ^ 32 at hy
  change (((cast64 x).val + (cast64 y).val) % (2 ^ 64)) % (2 ^ 32) =
    (x.val + y.val) % (2 ^ 32)
  rw [widen32_value, widen32_value, Nat.mod_eq_of_lt (by omega : x.val + y.val < 2 ^ 64)]

/-! Independent typed syntax for a finite function body. All binary arithmetic
operands have already undergone the C conversions required by the profile.
The constructors do not accept arbitrary mixed C types. -/

inductive Var : List CType → CType → Type where
  | here : Var (t :: Γ) t
  | there : Var Γ t → Var (s :: Γ) t

inductive Env : List CType → Type where
  | nil : Env []
  | cons : Value t → Env Γ → Env (t :: Γ)

def lookup : Var Γ t → Env Γ → Value t
  | .here, .cons v _ => v
  | .there i, .cons _ e => lookup i e

inductive Expr : List CType → CType → Type where
  | var : Var Γ t → Expr Γ t
  | lit : Value t → Expr Γ t
  | toBool : Expr Γ t → Expr Γ .bool
  | to32 : Expr Γ t → Expr Γ .u32
  | to64 : Expr Γ t → Expr Γ .u64
  | add32 : Expr Γ .u32 → Expr Γ .u32 → Expr Γ .u32
  | sub32 : Expr Γ .u32 → Expr Γ .u32 → Expr Γ .u32
  | add64 : Expr Γ .u64 → Expr Γ .u64 → Expr Γ .u64
  | sub64 : Expr Γ .u64 → Expr Γ .u64 → Expr Γ .u64
  | eq32 : Expr Γ .u32 → Expr Γ .u32 → Expr Γ .sint
  | lt32 : Expr Γ .u32 → Expr Γ .u32 → Expr Γ .sint
  | lnot : Expr Γ t → Expr Γ .sint

def eval : Expr Γ t → Env Γ → Value t
  | .var v, ρ => lookup v ρ
  | .lit v, _ => v
  | .toBool a, ρ => castBool (eval a ρ)
  | .to32 a, ρ => cast32 (eval a ρ)
  | .to64 a, ρ => cast64 (eval a ρ)
  | .add32 a b, ρ => add32 (eval a ρ) (eval b ρ)
  | .sub32 a b, ρ => sub32 (eval a ρ) (eval b ρ)
  | .add64 a b, ρ => add64 (eval a ρ) (eval b ρ)
  | .sub64 a b, ρ => sub64 (eval a ρ) (eval b ρ)
  | .eq32 a b, ρ => eq32 (eval a ρ) (eval b ρ)
  | .lt32 a b, ρ => lt32 (eval a ρ) (eval b ρ)
  | .lnot a, ρ => lnot (eval a ρ)

-- Initialized scalar local (fresh name), if/else and return with explicit
-- conversion to the declared result type. No fallthrough or mutable objects.
inductive Body : List CType → CType → Type where
  | ret : Expr Γ t → Body Γ t
  | local : Expr Γ a → Body (a :: Γ) t → Body Γ t
  | branch : Expr Γ c → Body Γ t → Body Γ t → Body Γ t

def execute : Body Γ t → Env Γ → Value t
  | .ret e, ρ => eval e ρ
  | .local init rest, ρ => execute rest (.cons (eval init ρ) ρ)
  | .branch c yes no, ρ => if truth (eval c ρ) then execute yes ρ else execute no ρ

inductive Runs : {Γ : List CType} → {t : CType} → Env Γ → Body Γ t → Value t → Prop where
  | ret (ρ : Env Γ) (e : Expr Γ t) : Runs ρ (.ret e) (eval e ρ)
  | local {ρ : Env Γ} {init : Expr Γ a} {rest : Body (a :: Γ) t} {v : Value t} :
      Runs (.cons (eval init ρ) ρ) rest v → Runs ρ (.local init rest) v
  | yes {ρ : Env Γ} {c : Expr Γ a} {l r : Body Γ t} {v : Value t} :
      truth (eval c ρ) = true → Runs ρ l v → Runs ρ (.branch c l r) v
  | no {ρ : Env Γ} {c : Expr Γ a} {l r : Body Γ t} {v : Value t} :
      truth (eval c ρ) = false → Runs ρ r v → Runs ρ (.branch c l r) v

theorem runs_sound {ρ : Env Γ} {p : Body Γ t} {v : Value t}
    (h : Runs ρ p v) : execute p ρ = v := by
  induction h <;> simp_all [execute] <;> try rfl

theorem runs_complete (p : Body Γ t) (ρ : Env Γ) : Runs ρ p (execute p ρ) := by
  revert ρ
  induction p with
  | ret e => intro ρ; exact Runs.ret ρ e
  | «local» init rest ih => intro ρ; exact Runs.local (ih (.cons (eval init ρ) ρ))
  | branch c l r ihL ihR =>
    intro ρ
    cases hc : truth (eval c ρ) with
    | false => simpa [execute, hc] using (Runs.no (l := l) hc (ihR ρ))
    | true => simpa [execute, hc] using (Runs.yes (r := r) hc (ihL ρ))

theorem runs_total (p : Body Γ t) (ρ : Env Γ) : ∃ v, Runs ρ p v :=
  ⟨execute p ρ, runs_complete p ρ⟩

theorem runs_deterministic {ρ : Env Γ} {p : Body Γ t} {x y : Value t}
    (hx : Runs ρ p x) (hy : Runs ρ p y) : x = y :=
  (runs_sound hx).symm.trans (runs_sound hy)

def behavior (p : Body Γ t) (ρ : Env Γ) : Theory.Beh (Theory.Outcome (Value t)) :=
  fun o => ∃ v, Runs ρ p v ∧ o = .returned v

theorem behavior_defined (p : Body Γ t) (ρ : Env Γ) :
    Theory.HasBehavior (behavior p ρ) ∧ Theory.MustReturn (behavior p ρ) ∧
      Theory.AllDefined (behavior p ρ) := by
  have ht : Theory.MustReturn (behavior p ρ) := by
    intro o ho
    obtain ⟨v, _, hv⟩ := ho
    exact ⟨v, hv⟩
  exact ⟨⟨.returned (execute p ρ), execute p ρ, runs_complete p ρ, rfl⟩,
    ht, Theory.must_return_defined ht⟩

/-! Primitive/value bridges only. No Core-to-C AST translation in T5a. -/

def encodeWord (x : Core.Word) : Value .u32 := ⟨x.toNat, Core.word_range x⟩

def decodeWord (x : Value .u32) : Core.Word := BitVec.ofNatLT x.val x.isLt

def WordRep (x : Core.Word) (y : Value .u32) : Prop := y.val = x.toNat

def BoolRep (b : Bool) (v : Value .bool) : Prop := v.val = flag b

def decodeBool (v : Value .bool) : Bool := truth v

theorem word_roundtrip (x : Core.Word) : decodeWord (encodeWord x) = x := rfl

theorem word_roundtrip_reverse (x : Value .u32) : encodeWord (decodeWord x) = x := by
  apply Fin.ext
  rfl

theorem word_rep_decodes : Theory.DecodesRelation WordRep (fun x => some (decodeWord x)) := by
  intro x y h
  have he : decodeWord y = x := BitVec.toNat_inj.mp h
  exact congrArg some he

theorem word_coverage :
    Theory.ConfigCoverage (fun (_ : Core.Word) => True) (fun (_ : Value .u32) => True) WordRep := by
  constructor
  · intro x _
    exact ⟨encodeWord x, True.intro, rfl⟩
  · intro y _
    exact ⟨decodeWord y, True.intro, rfl⟩

theorem bool_rep_decodes : Theory.DecodesRelation BoolRep (fun v => some (decodeBool v)) := by
  intro b v h
  cases b <;> simp [decodeBool, truth, BoolRep, flag] at h ⊢ <;> omega

theorem bool_coverage :
    Theory.ConfigCoverage (fun (_ : Bool) => True) (fun (_ : Value .bool) => True) BoolRep := by
  constructor
  · intro b _
    exact ⟨boolFlag b, True.intro, boolFlag_value b⟩
  · intro v _
    have hv := v.isLt
    change v.val < 2 at hv
    by_cases hz : v.val = 0
    · exact ⟨false, True.intro, hz⟩
    · exact ⟨true, True.intro, by change v.val = 1; omega⟩

theorem add_bridge (x y : Core.Word) :
    add32 (encodeWord x) (encodeWord y) = encodeWord (x + y) := by
  apply Fin.ext
  exact (Core.add_mod x y).symm

theorem sub_bridge (x y : Core.Word) :
    sub32 (encodeWord x) (encodeWord y) = encodeWord (x - y) := by
  apply Fin.ext
  exact (Core.sub_mod x y).symm

theorem widened_add_bridge (x y : Core.Word) :
    cast32 (add64 (cast64 (encodeWord x)) (cast64 (encodeWord y))) =
      encodeWord (x + y) := by
  rw [widened_add_agrees, add_bridge]

theorem eq_bridge (x y : Core.Word) :
    castBool (eq32 (encodeWord x) (encodeWord y)) = boolFlag (Core.wordEq x y) := by
  have h : (decide (x.toNat = y.toNat) : Bool) = Core.wordEq x y := by
    simp [Core.wordEq, BitVec.toNat_inj]
  change castBool (intFlag (decide (x.toNat = y.toNat))) = _
  rw [cast_bool_intFlag, h]

theorem lt_bridge (x y : Core.Word) :
    castBool (lt32 (encodeWord x) (encodeWord y)) = boolFlag (Core.wordLt x y) := by
  change castBool (intFlag (decide (x.toNat < y.toNat))) = _
  rw [cast_bool_intFlag]
  rfl

theorem not_bridge (b : Bool) :
    castBool (lnot (boolFlag b)) = boolFlag (!b) := by
  simp [lnot, truth_boolFlag, cast_bool_intFlag]

theorem conditional_truth_bridge (b : Bool) : truth (boolFlag b) = b :=
  truth_boolFlag b

-- Unit is represented by a deliberately chosen uint32_t zero sentinel, not
-- by a C value of type void. Only zero is in the advertised Unit encoding.
def UnitRep (_ : Unit) (x : Value .u32) : Prop := x.val = 0

def unitValue : Value .u32 := wrap .u32 0

theorem unit_coverage :
    Theory.ConfigCoverage (fun (_ : Unit) => True) (fun (v : Value .u32) => v.val = 0) UnitRep := by
  constructor
  · intro u _
    exact ⟨unitValue, rfl, rfl⟩
  · intro v hv
    exact ⟨(), True.intro, hv⟩

theorem unit_decode_unique (x : Value .u32) (h : UnitRep () x) : x = unitValue := by
  apply Fin.ext
  exact h

/-! Boundary counterexamples. Signed arithmetic and shifts are intentionally
not AST constructors; this auxiliary check illustrates the signed overflow
rule for the stipulated 32-bit int, rather than defining it as unsigned wrap. -/
def signedAdd (x y : Int) : Option Int :=
  if (-2147483648 : Int) ≤ x ∧ x ≤ 2147483647 ∧
      -2147483648 ≤ y ∧ y ≤ 2147483647 ∧
      -2147483648 ≤ x + y ∧ x + y ≤ 2147483647
  then some (x + y) else none

theorem signed_overflow_excluded : signedAdd 2147483647 1 = none := by decide
theorem signed_in_range : signedAdd 10 (-3) = some 7 := by decide

theorem add_max_wrap : (add32 (wrap .u32 4294967295) (wrap .u32 1)).val = 0 := by decide
theorem sub_zero_wrap : (sub32 (wrap .u32 0) (wrap .u32 1)).val = 4294967295 := by decide
theorem add64_max_wrap : (add64 (wrap .u64 18446744073709551615) (wrap .u64 1)).val = 0 := by decide
theorem sub64_zero_wrap : (sub64 (wrap .u64 0) (wrap .u64 1)).val = 18446744073709551615 := by decide
theorem narrowing_wrap : (cast32 (wrap .u64 4294967296)).val = 0 := by decide
theorem bool_cast_not_mod2 : (castBool (wrap .u32 2)).val = 1 := by decide
theorem compare_unsigned_max : (lt32 (wrap .u32 4294967295) (wrap .u32 0)).val = 0 := by decide
theorem compare_equal : (eq32 (wrap .u32 7) (wrap .u32 7)).val = 1 := by decide
theorem not_nonzero : (lnot (wrap .u32 2)).val = 0 := by decide
theorem intflag_is_not_bool : CType.sint ≠ CType.bool := by decide

-- Manually authored C-model body only: if (x) { uint32_t y = x + 1u;
-- return y - 1u; } else { return 7u; }. Not a generated Core translation.
def sampleBody : Body [.u32] .u32 :=
  .branch (.var .here)
    (.local (.add32 (.var .here) (.lit (wrap .u32 1)))
      (.ret (.sub32 (.var .here) (.lit (wrap .u32 1)))))
    (.ret (.lit (wrap .u32 7)))

theorem sample_zero : (execute sampleBody (.cons (wrap .u32 0) .nil)).val = 7 := by decide
theorem sample_max : (execute sampleBody (.cons (wrap .u32 4294967295) .nil)).val =
    4294967295 := by decide

#check_failure (Expr.add32 (Expr.lit (wrap .bool 1)) (Expr.lit (wrap .u32 1)) : Expr [] .u32)
#check_failure (Expr.eq32 (Expr.lit (wrap .u32 1)) (Expr.lit (wrap .u32 1)) : Expr [] .bool)
#check_failure (Expr.var Var.here : Expr [] .u32)
#check_failure (Expr.div : Expr [] .u32)
#check_failure (Expr.shl : Expr [] .u32)
#check_failure (Body.loop : Body [] .u32)
#check_failure (Expr.call : Expr [] .u32)

end ProofScript.C11
