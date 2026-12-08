import ProofScript.Theory.Core

/-! ECMA-262 2025 (16th edition), restricted primitive scalar value semantics.
The word and exact-integer indices are refinement domains of the same actual
Number type, not new JavaScript runtime types. Positive zero only in admitted
computations; no arbitrary floating-point operations or implicit coercion.
See T5B-RESEARCH for the binary64 and host correspondence boundary. -/
namespace ProofScript.ES2025

abbrev U32 := Fin (2 ^ 32)
def ExactRange (z : Int) : Prop := -(2 ^ 53 : Int) < z ∧ z < 2 ^ 53
abbrev ExactInt := {z : Int // ExactRange z}

/-- A positive integer with a normalized binary64 significand and exponent
-e in [-52,0]. The equality is an exact dyadic rational representation. -/
def Binary64Magnitude (n : Nat) : Prop :=
  n = 0 ∨ ∃ m e : Nat, 2 ^ 52 ≤ m ∧ m < 2 ^ 53 ∧ e ≤ 52 ∧ m = n * 2 ^ e

theorem normalize_magnitude (k n : Nat) (hp : 0 < n) (hb : n < 2 ^ (k + 1)) :
    ∃ m e : Nat, 2 ^ k ≤ m ∧ m < 2 ^ (k + 1) ∧ e ≤ k ∧ m = n * 2 ^ e := by
  induction k generalizing n with
  | zero =>
    have hn : n = 1 := by omega
    subst n
    exact ⟨1, 0, by decide, by decide, by decide, rfl⟩
  | succ k ih =>
    by_cases hl : 2 ^ (k + 1) ≤ n
    · exact ⟨n, 0, hl, hb, Nat.zero_le _, by simp⟩
    · obtain ⟨m, e, hm, hmb, he, hme⟩ := ih n hp (by omega)
      refine ⟨m * 2, e + 1, ?_, ?_, by omega, ?_⟩
      · rw [Nat.pow_succ]
        omega
      · rw [Nat.pow_succ]
        omega
      · rw [Nat.pow_succ, ← Nat.mul_assoc, ← hme]

theorem exact_magnitude (n : Nat) (h : n < 2 ^ 53) : Binary64Magnitude n := by
  by_cases hz : n = 0
  · exact Or.inl hz
  · exact Or.inr (normalize_magnitude 52 n (by omega) h)

theorem exact_number_representable (z : ExactInt) : Binary64Magnitude z.val.natAbs := by
  have h := z.property
  unfold ExactRange at h
  apply exact_magnitude
  omega

def numberOfWord (x : U32) : ExactInt :=
  ⟨(x.val : Int), by have h := x.isLt; unfold ExactRange; constructor <;> omega⟩

-- Exact mathematical result of IEEE 754 roundTiesToEven on these operands:
-- all operands and sums/differences are representable, with +0 for zero.
def numberAdd (x y : U32) : ExactInt :=
  ⟨(x.val : Int) + (y.val : Int), by
    have hx := x.isLt
    have hy := y.isLt
    unfold ExactRange
    constructor <;> omega⟩

def numberSub (x y : U32) : ExactInt :=
  ⟨(x.val : Int) - (y.val : Int), by
    have hx := x.isLt
    have hy := y.isLt
    unfold ExactRange
    constructor <;> omega⟩

theorem add_number_bound (x y : U32) :
    0 ≤ (numberAdd x y).val ∧ (numberAdd x y).val < 2 ^ 33 := by
  have hx := x.isLt
  have hy := y.isLt
  change 0 ≤ (x.val : Int) + y.val ∧ (x.val : Int) + y.val < 2 ^ 33
  omega

theorem sub_number_bound (x y : U32) :
    -(2 ^ 32 : Int) < (numberSub x y).val ∧ (numberSub x y).val < 2 ^ 32 := by
  have hx := x.isLt
  have hy := y.isLt
  change -(2 ^ 32 : Int) < (x.val : Int) - y.val ∧ (x.val : Int) - y.val < 2 ^ 32
  omega

theorem add_number_exact (x y : U32) : Binary64Magnitude (numberAdd x y).val.natAbs :=
  exact_number_representable _

theorem sub_number_exact (x y : U32) : Binary64Magnitude (numberSub x y).val.natAbs :=
  exact_number_representable _

-- ToUint32 after ToNumber on an already finite integral Number.
-- Int.emod is mathematical modulo with positive modulus, not JS remainder %.
def toUint32 (n : ExactInt) : U32 :=
  ⟨(n.val % 4294967296).toNat, by
    have h₀ := Int.emod_nonneg n.val (by decide : (4294967296 : Int) ≠ 0)
    have h₁ := Int.emod_lt_of_pos n.val (by decide : (0 : Int) < 4294967296)
    omega⟩

-- The unsigned shift count is fixed at zero, hence zero-fill shift leaves
-- the converted left operand unchanged (no arbitrary shift instruction).
def unsignedShiftZero (n : ExactInt) : U32 := toUint32 n

theorem uint32_identity (x : U32) : toUint32 (numberOfWord x) = x := by
  apply Fin.ext
  have hx := x.isLt
  change (((x.val : Int) % 4294967296).toNat) = x.val
  omega

theorem uint32_idempotent (n : ExactInt) :
    toUint32 (numberOfWord (toUint32 n)) = toUint32 n := uint32_identity _

def eqNumber (x y : U32) : Bool := decide (x.val = y.val)
def ltNumber (x y : U32) : Bool := decide (x.val < y.val)
def notBool (b : Bool) : Bool := !b

inductive NullValue where
  | null
  deriving DecidableEq, Repr

inductive JType where
  | bool
  | word
  | exact
  | unit
  deriving DecidableEq, Repr

abbrev Value : JType → Type
  | .bool => Bool
  | .word => U32
  | .exact => ExactInt
  | .unit => NullValue

/-! Independent typed, post-admission JavaScript AST. Add/sub compute exact
Number intermediate, not modular words; only >>>0 makes a word again.
Typed Boolean conditions correspond to ToBoolean on already Boolean values.
No arbitrary dynamic coercion, property access or calls. -/
inductive Var : List JType → JType → Type where
  | here : Var (t :: Γ) t
  | there : Var Γ t → Var (s :: Γ) t

inductive Env : List JType → Type where
  | nil : Env []
  | cons : Value t → Env Γ → Env (t :: Γ)

def lookup : Var Γ t → Env Γ → Value t
  | .here, .cons v _ => v
  | .there i, .cons _ rest => lookup i rest

inductive Expr : List JType → JType → Type where
  | var : Var Γ t → Expr Γ t
  | lit : Value t → Expr Γ t
  | plus : Expr Γ .word → Expr Γ .word → Expr Γ .exact
  | minus : Expr Γ .word → Expr Γ .word → Expr Γ .exact
  | asNumber : Expr Γ .word → Expr Γ .exact
  | shiftZero : Expr Γ .exact → Expr Γ .word
  | strictEq : Expr Γ .word → Expr Γ .word → Expr Γ .bool
  | less : Expr Γ .word → Expr Γ .word → Expr Γ .bool
  | not : Expr Γ .bool → Expr Γ .bool
  | cond : Expr Γ .bool → Expr Γ t → Expr Γ t → Expr Γ t

def eval : Expr Γ t → Env Γ → Value t
  | .var v, ρ => lookup v ρ
  | .lit v, _ => v
  | .plus a b, ρ => numberAdd (eval a ρ) (eval b ρ)
  | .minus a b, ρ => numberSub (eval a ρ) (eval b ρ)
  | .asNumber a, ρ => numberOfWord (eval a ρ)
  | .shiftZero a, ρ => unsignedShiftZero (eval a ρ)
  | .strictEq a b, ρ => eqNumber (eval a ρ) (eval b ρ)
  | .less a b, ρ => ltNumber (eval a ρ) (eval b ρ)
  | .not a, ρ => notBool (eval a ρ)
  | .cond c l r, ρ => if (eval c ρ : Bool) then eval l ρ else eval r ρ

inductive Body : List JType → JType → Type where
  | ret : Expr Γ t → Body Γ t
  | bind : Expr Γ a → Body (a :: Γ) t → Body Γ t
  | branch : Expr Γ .bool → Body Γ t → Body Γ t → Body Γ t

def execute : Body Γ t → Env Γ → Value t
  | .ret e, ρ => eval e ρ
  | .bind e rest, ρ => execute rest (.cons (eval e ρ) ρ)
  | .branch c l r, ρ => if (eval c ρ : Bool) then execute l ρ else execute r ρ

inductive Runs : {Γ : List JType} → {t : JType} → Env Γ → Body Γ t → Value t → Prop where
  | ret (ρ : Env Γ) (e : Expr Γ t) : Runs ρ (.ret e) (eval e ρ)
  | bind {ρ : Env Γ} {e : Expr Γ a} {rest : Body (a :: Γ) t} {v : Value t} :
      Runs (.cons (eval e ρ) ρ) rest v → Runs ρ (.bind e rest) v
  | yes {ρ : Env Γ} {c : Expr Γ .bool} {l r : Body Γ t} {v : Value t} :
      eval c ρ = true → Runs ρ l v → Runs ρ (.branch c l r) v
  | no {ρ : Env Γ} {c : Expr Γ .bool} {l r : Body Γ t} {v : Value t} :
      eval c ρ = false → Runs ρ r v → Runs ρ (.branch c l r) v

theorem runs_sound {ρ : Env Γ} {p : Body Γ t} {v : Value t}
    (h : Runs ρ p v) : execute p ρ = v := by
  induction h <;> simp_all [execute] <;> try rfl

theorem runs_complete (p : Body Γ t) (ρ : Env Γ) : Runs ρ p (execute p ρ) := by
  revert ρ
  induction p with
  | ret e => intro ρ; exact Runs.ret ρ e
  | bind e rest ih => intro ρ; exact Runs.bind (ih (.cons (eval e ρ) ρ))
  | branch c l r ihL ihR =>
    intro ρ
    cases hc : eval c ρ with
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

/-! Primitive bridges, not actual Core-to-JS translation. -/
def encodeWord (x : Core.Word) : U32 := ⟨x.toNat, Core.word_range x⟩
def decodeWord (x : U32) : Core.Word := BitVec.ofNatLT x.val x.isLt
def WordRep (x : Core.Word) (y : U32) : Prop := y.val = x.toNat

theorem word_roundtrip (x : Core.Word) : decodeWord (encodeWord x) = x := rfl

theorem word_roundtrip_reverse (x : U32) : encodeWord (decodeWord x) = x := by
  apply Fin.ext
  rfl

theorem word_rep_decodes : Theory.DecodesRelation WordRep (fun x => some (decodeWord x)) := by
  intro x y h
  have he : decodeWord y = x := BitVec.toNat_inj.mp h
  exact congrArg some he

theorem word_coverage :
    Theory.ConfigCoverage (fun (_ : Core.Word) => True) (fun (_ : U32) => True) WordRep := by
  constructor
  · intro x _
    exact ⟨encodeWord x, True.intro, rfl⟩
  · intro y _
    exact ⟨decodeWord y, True.intro, rfl⟩

theorem bool_coverage :
    Theory.ConfigCoverage (fun (_ : Bool) => True) (fun (_ : Bool) => True) Eq := by
  constructor
  · intro b _
    exact ⟨b, True.intro, rfl⟩
  · intro b _
    exact ⟨b, True.intro, rfl⟩

theorem bool_rep_decodes : Theory.DecodesRelation (fun a b : Bool => a = b) some := by
  intro a b h
  exact congrArg some h.symm

def UnitRep (_ : Unit) (n : NullValue) : Prop := n = .null

theorem unit_coverage :
    Theory.ConfigCoverage (fun (_ : Unit) => True) (fun (_ : NullValue) => True) UnitRep := by
  constructor
  · intro u _
    exact ⟨.null, True.intro, rfl⟩
  · intro n _
    cases n
    exact ⟨(), True.intro, rfl⟩

theorem unit_rep_decodes : Theory.DecodesRelation UnitRep (fun _ => some ()) := by
  intro u n h
  cases u
  rfl

theorem add_bridge (x y : Core.Word) :
    unsignedShiftZero (numberAdd (encodeWord x) (encodeWord y)) = encodeWord (x + y) := by
  apply Fin.ext
  change (((x.toNat : Int) + (y.toNat : Int)) % 4294967296).toNat = (x + y).toNat
  rw [Core.add_mod]
  omega

theorem sub_bridge (x y : Core.Word) :
    unsignedShiftZero (numberSub (encodeWord x) (encodeWord y)) = encodeWord (x - y) := by
  apply Fin.ext
  change (((x.toNat : Int) - (y.toNat : Int)) % 4294967296).toNat = (x - y).toNat
  rw [Core.sub_mod]
  have hx := Core.word_range x
  have hy := Core.word_range y
  omega

theorem eq_bridge (x y : Core.Word) :
    eqNumber (encodeWord x) (encodeWord y) = Core.wordEq x y := by
  simp [eqNumber, encodeWord, Core.wordEq, BitVec.toNat_inj]

theorem lt_bridge (x y : Core.Word) :
    ltNumber (encodeWord x) (encodeWord y) = Core.wordLt x y := rfl

theorem not_bridge (b : Bool) : notBool b = !b := rfl

-- On admitted primitive Boolean values ToBoolean is identity.
def toBooleanOnBool (b : Bool) : Bool := b
theorem condition_bridge (b : Bool) : toBooleanOnBool b = b := rfl

/-! Host boundary classification: integral Number payload is a mathematical
value supplied by classification of the actual runtime primitive. Other
classes deliberately lose payload because they are rejected, not coerced.
No full ToNumber model and no parser or host classifier implementation. -/
inductive HostValue where
  | integer (z : Int)
  | negativeZero
  | fractional
  | nan
  | posInfinity
  | negInfinity
  | boolean (b : Bool)
  | null
  | undefined
  | string
  | object
  | bigint
  | symbol
  deriving DecidableEq, Repr

def admitWord : HostValue → Option U32
  | .integer z =>
    if h : 0 ≤ z ∧ z < 4294967296 then
      some ⟨z.toNat, by omega⟩
    else none
  | _ => none

def admitBool : HostValue → Option Bool
  | .boolean b => some b
  | _ => none

def admitUnit : HostValue → Option NullValue
  | .null => some .null
  | _ => none

theorem host_word_accept (x : U32) : admitWord (.integer (x.val : Int)) = some x := by
  have hx := x.isLt
  have h : 0 ≤ (x.val : Int) ∧ (x.val : Int) < 4294967296 := by omega
  simp [admitWord, h]

theorem host_word_reject_range (z : Int) (h : ¬ (0 ≤ z ∧ z < 4294967296)) :
    admitWord (.integer z) = none := by simp [admitWord, h]

theorem host_word_accept_sound (v : HostValue) (x : U32) (h : admitWord v = some x) :
    v = .integer (x.val : Int) := by
  cases v <;> simp [admitWord] at h
  rename_i z
  obtain ⟨hz, he⟩ := h
  have hv := congrArg Fin.val he
  change z.toNat = x.val at hv
  congr 1
  omega

theorem host_word_reject_coercion :
    admitWord .negativeZero = none ∧ admitWord .fractional = none ∧
    admitWord .nan = none ∧ admitWord .posInfinity = none ∧
    admitWord .negInfinity = none ∧ admitWord (.boolean true) = none ∧
    admitWord .null = none ∧ admitWord .undefined = none ∧
    admitWord .string = none ∧ admitWord .object = none ∧
    admitWord .bigint = none ∧ admitWord .symbol = none := by decide

theorem host_bool_accept (b : Bool) : admitBool (.boolean b) = some b := rfl
theorem host_bool_no_truthiness : admitBool (.integer 1) = none ∧ admitBool .string = none := by decide
theorem host_unit_accept : admitUnit .null = some .null := rfl
theorem host_unit_no_undefined : admitUnit .undefined = none := rfl

def word (n : Nat) : U32 := ⟨n % (2 ^ 32), Nat.mod_lt _ (by decide)⟩

theorem raw_sum_not_wrapped : (numberAdd (word 4294967295) (word 1)).val = 4294967296 := by decide
theorem raw_difference_negative : (numberSub (word 0) (word 1)).val = -1 := by decide
theorem max_add_wrap : (unsignedShiftZero (numberAdd (word 4294967295) (word 1))).val = 0 := by decide
theorem zero_sub_wrap : (unsignedShiftZero (numberSub (word 0) (word 1))).val = 4294967295 := by decide
theorem max_plus_max : (unsignedShiftZero (numberAdd (word 4294967295) (word 4294967295))).val =
    4294967294 := by decide
theorem unsigned_max_comparison : ltNumber (word 4294967295) (word 0) = false := by decide
theorem strict_equality_example : eqNumber (word 7) (word 7) = true := by decide
theorem reject_out_of_range : admitWord (.integer 4294967296) = none := by decide
theorem reject_negative : admitWord (.integer (-1)) = none := by decide

-- Independently authored JS model body, not a Core translation:
-- if (x < 10) { const y = (x + 1) >>> 0; return (y+y) >>> 0; }
-- else return (x-1) >>> 0;
def sampleBody : Body [.word] .word :=
  .branch (.less (.var .here) (.lit (word 10)))
    (.bind (.shiftZero (.plus (.var .here) (.lit (word 1))))
      (.ret (.shiftZero (.plus (.var .here) (.var .here)))))
    (.ret (.shiftZero (.minus (.var .here) (.lit (word 1)))))

theorem sample_true : (execute sampleBody (.cons (word 1) .nil)).val = 4 := by decide
theorem sample_false : (execute sampleBody (.cons (word 10) .nil)).val = 9 := by decide
theorem sample_max : (execute sampleBody (.cons (word 4294967295) .nil)).val = 4294967294 := by decide

#check_failure (Expr.plus (Expr.lit true) (Expr.lit (word 1)) : Expr [] .exact)
#check_failure (Expr.plus (Expr.lit (word 1)) (Expr.lit (word 1)) : Expr [] .word)
#check_failure (Expr.cond (Expr.lit (word 1)) (Expr.lit true) (Expr.lit false) : Expr [] .bool)
#check_failure (Expr.var Var.here : Expr [] .word)
#check_failure (Expr.mul : Expr [] .word)
#check_failure (Expr.div : Expr [] .word)
#check_failure (Expr.call : Expr [] .word)
#check_failure (Expr.looseEq : Expr [] .bool)
#check_failure (Body.loop : Body [] .word)

end ProofScript.ES2025
