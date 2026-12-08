import ProofScript.Theory.Core

/-! Restricted WebAssembly Core 1.0, all runtime operands i32.
The mathematical integer domain and stack machine precede Core bridges.
No decoder, compiler, module instantiation or general control labels. -/
namespace ProofScript.Wasm1

abbrev I32 := Fin (2 ^ 32)
def bits (n : Nat) : I32 := ⟨n % (2 ^ 32), Nat.mod_lt _ (by decide)⟩
def add32 (x y : I32) : I32 := bits (x.val + y.val)
def sub32 (x y : I32) : I32 := bits (2 ^ 32 + x.val - y.val)
def truth (b : Bool) : I32 := if b then bits 1 else bits 0
def eq32 (x y : I32) : I32 := truth (decide (x.val = y.val))
def ltU32 (x y : I32) : I32 := truth (decide (x.val < y.val))
def eqz32 (x : I32) : I32 := truth (decide (x.val = 0))
def nonzero (x : I32) : Bool := decide (x.val ≠ 0)

inductive Stack : Nat → Type where
  | nil : Stack 0
  | push : I32 → Stack h → Stack (h + 1)

def top : Stack (h + 1) → I32
  | .push v _ => v

def pop : Stack (h + 1) → Stack h
  | .push _ s => s

abbrev Locals (n : Nat) := Fin n → I32
abbrev State (n h : Nat) := Locals n × Stack h

/-- Height indices suffice because every actual operand is i32. Local indices
are bounded by the declared frame. -/
inductive Instr (n : Nat) : Nat → Nat → Type where
  | const : I32 → Instr n h (h + 1)
  | get : Fin n → Instr n h (h + 1)
  | set : Fin n → Instr n (h + 1) h
  | drop : Instr n (h + 1) h
  | add : Instr n (h + 2) (h + 1)
  | sub : Instr n (h + 2) (h + 1)
  | eq : Instr n (h + 2) (h + 1)
  | ltU : Instr n (h + 2) (h + 1)
  | eqz : Instr n (h + 1) (h + 1)

def binary (f : I32 → I32 → I32) (s : Stack (h + 2)) : Stack (h + 1) :=
  .push (f (top (pop s)) (top s)) (pop (pop s))

def step : Instr n h k → State n h → State n k
  | .const v, (l,s) => (l,.push v s)
  | .get i, (l,s) => (l,.push (l i) s)
  | .set i, (l,s) => (fun j => if j = i then top s else l j, pop s)
  | .drop, (l,s) => (l,pop s)
  | .add, (l,s) => (l,binary add32 s)
  | .sub, (l,s) => (l,binary sub32 s)
  | .eq, (l,s) => (l,binary eq32 s)
  | .ltU, (l,s) => (l,binary ltU32 s)
  | .eqz, (l,s) => (l,.push (eqz32 (top s)) (pop s))

/-- MVP block types [] -> [] and [] -> [i32]. A branch starts with its
own empty operand segment; the caller's residual stack is inaccessible. -/
inductive Code (n : Nat) : Nat → Nat → Type where
  | empty : Code n h h
  | single : Instr n h k → Code n h k
  | seq : Code n h k → Code n k m → Code n h m
  | ifZero : Code n 0 0 → Code n 0 0 → Code n (h + 1) h
  | ifOne : Code n 0 1 → Code n 0 1 → Code n (h + 1) (h + 1)

def attach0 (s : Stack h) (r : State n 0) : State n h := (r.1,s)
def attach1 (s : Stack h) (r : State n 1) : State n (h + 1) :=
  (r.1,.push (top r.2) s)

def exec : Code n h k → State n h → State n k
  | .empty, s => s
  | .single i, s => step i s
  | .seq a b, s => exec b (exec a s)
  | .ifZero a b, (l,s) =>
    attach0 (pop s) (if nonzero (top s) then exec a (l,.nil) else exec b (l,.nil))
  | .ifOne a b, (l,s) =>
    attach1 (pop s) (if nonzero (top s) then exec a (l,.nil) else exec b (l,.nil))

/-- Separate finite derivation judgment, primitive steps use the specified
numeric/local transition; branches record only the selected derivation. -/
inductive Runs {n : Nat} : {h k : Nat} → Code n h k → State n h → State n k → Prop where
  | empty (s : State n h) : Runs .empty s s
  | single (i : Instr n h k) (s : State n h) : Runs (.single i) s (step i s)
  | seq {a : Code n h k} {b : Code n k m} {s : State n h} {t : State n k} {u : State n m} :
    Runs a s t → Runs b t u → Runs (.seq a b) s u
  | ifZeroYes {a b : Code n 0 0} {l : Locals n} {s : Stack (h+1)} {r : State n 0} :
    nonzero (top s) = true → Runs a (l,.nil) r → Runs (.ifZero a b) (l,s) (attach0 (pop s) r)
  | ifZeroNo {a b : Code n 0 0} {l : Locals n} {s : Stack (h+1)} {r : State n 0} :
    nonzero (top s) = false → Runs b (l,.nil) r → Runs (.ifZero a b) (l,s) (attach0 (pop s) r)
  | ifOneYes {a b : Code n 0 1} {l : Locals n} {s : Stack (h+1)} {r : State n 1} :
    nonzero (top s) = true → Runs a (l,.nil) r → Runs (.ifOne a b) (l,s) (attach1 (pop s) r)
  | ifOneNo {a b : Code n 0 1} {l : Locals n} {s : Stack (h+1)} {r : State n 1} :
    nonzero (top s) = false → Runs b (l,.nil) r → Runs (.ifOne a b) (l,s) (attach1 (pop s) r)

theorem runs_sound {p : Code n h k} {s : State n h} {r : State n k}
    (hr : Runs p s r) : exec p s = r := by
  induction hr <;> simp_all [exec]

theorem runs_complete (p : Code n h k) (s : State n h) : Runs p s (exec p s) := by
  revert s
  induction p with
  | empty => intro s; exact Runs.empty s
  | single i => intro s; exact Runs.single i s
  | seq a b ihA ihB => intro s; exact Runs.seq (ihA s) (ihB (exec a s))
  | ifZero a b ihA ihB =>
    intro s
    rcases s with ⟨l,s⟩
    cases hc : nonzero (top s) with
    | false => simpa [exec, hc] using (Runs.ifZeroNo (a := a) hc (ihB (l,.nil)))
    | true => simpa [exec, hc] using (Runs.ifZeroYes (b := b) hc (ihA (l,.nil)))
  | ifOne a b ihA ihB =>
    intro s
    rcases s with ⟨l,s⟩
    cases hc : nonzero (top s) with
    | false => simpa [exec, hc] using (Runs.ifOneNo (a := a) hc (ihB (l,.nil)))
    | true => simpa [exec, hc] using (Runs.ifOneYes (b := b) hc (ihA (l,.nil)))

theorem runs_total (p : Code n h k) (s : State n h) : ∃ r, Runs p s r :=
  ⟨exec p s, runs_complete p s⟩

theorem runs_deterministic {p : Code n h k} {s : State n h} {r t : State n k}
    (hr : Runs p s r) (ht : Runs p s t) : r = t :=
  (runs_sound hr).symm.trans (runs_sound ht)

def behavior (p : Code n h k) (s : State n h) : Theory.Beh (Theory.Outcome (State n k)) :=
  fun o => ∃ r, Runs p s r ∧ o = .returned r

theorem behavior_defined (p : Code n h k) (s : State n h) :
    Theory.HasBehavior (behavior p s) ∧ Theory.MustReturn (behavior p s) ∧
      Theory.AllDefined (behavior p s) := by
  have ht : Theory.MustReturn (behavior p s) := by
    intro o ho
    obtain ⟨r, _, hv⟩ := ho
    exact ⟨r, hv⟩
  exact ⟨⟨.returned (exec p s), exec p s, runs_complete p s, rfl⟩,
    ht, Theory.must_return_defined ht⟩

/-- A terminal unreachable after a finite safe prefix is a trap, not
validation failure, divergence or undefined behavior. The portable Code
grammar excludes it; this is not general stack-polymorphic validation. -/
inductive Terminal (n : Nat) : Nat → Nat → Type where
  | normal : Code n h k → Terminal n h k
  | unreachable : Code n h m → Terminal n h k

def runTerminal : Terminal n h k → State n h → Theory.Outcome (State n k)
  | .normal p, s => .returned (exec p s)
  | .unreachable _, _ => .error

theorem terminal_traps (p : Code n h m) (s : State n h) :
    runTerminal (.unreachable p : Terminal n h k) s = .error := rfl

theorem normal_returns (p : Code n h k) (s : State n h) :
    runTerminal (.normal p) s = .returned (exec p s) := rfl

/-! Heterogeneous value bridges: Core's Word is BitVec, Wasm uses Fin.
Boolean is an interface invariant, never a separate Wasm operand type.
Unit returns zero values, not a dummy i32. -/
def encodeWord (x : Core.Word) : I32 := ⟨x.toNat, Core.word_range x⟩
def decodeWord (x : I32) : Core.Word := BitVec.ofNatLT x.val x.isLt
def WordRep (x : Core.Word) (y : I32) : Prop := y.val = x.toNat

theorem word_roundtrip (x : Core.Word) : decodeWord (encodeWord x) = x := rfl
theorem word_roundtrip_reverse (x : I32) : encodeWord (decodeWord x) = x := by
  apply Fin.ext
  rfl
theorem word_rep_decodes : Theory.DecodesRelation WordRep (fun x => some (decodeWord x)) := by
  intro x y h
  exact congrArg some (BitVec.toNat_inj.mp h)
theorem word_coverage :
    Theory.ConfigCoverage (fun (_ : Core.Word) => True) (fun (_ : I32) => True) WordRep := by
  constructor
  · intro x _
    exact ⟨encodeWord x, True.intro, rfl⟩
  · intro y _
    exact ⟨decodeWord y, True.intro, rfl⟩

def BoolRep (b : Bool) (x : I32) : Prop := x = truth b
def BoolValid (x : I32) : Prop := ∃ b, BoolRep b x
def decodeBool (x : I32) : Option Bool :=
  if x.val = 0 then some false else if x.val = 1 then some true else none

theorem bool_roundtrip (b : Bool) : decodeBool (truth b) = some b := by
  cases b <;> decide
theorem bool_rep_decodes : Theory.DecodesRelation BoolRep decodeBool := by
  intro b x h
  change x = truth b at h
  rw [h]
  exact bool_roundtrip b
theorem bool_coverage :
    Theory.ConfigCoverage (fun (_ : Bool) => True) BoolValid BoolRep := by
  constructor
  · intro b _
    exact ⟨truth b, ⟨b,rfl⟩, rfl⟩
  · intro x h
    obtain ⟨b,hb⟩ := h
    exact ⟨b,True.intro,hb⟩

def UnitRep (_ : Unit) (s : Stack 0) : Prop := s = .nil
theorem unit_coverage :
    Theory.ConfigCoverage (fun (_ : Unit) => True) (fun (_ : Stack 0) => True) UnitRep := by
  constructor
  · intro u _
    exact ⟨.nil,True.intro,rfl⟩
  · intro s _
    cases s
    exact ⟨(),True.intro,rfl⟩
theorem unit_rep_decodes : Theory.DecodesRelation UnitRep (fun _ => some ()) := by
  intro u s _
  cases u
  rfl

theorem add_bridge (x y : Core.Word) :
    add32 (encodeWord x) (encodeWord y) = encodeWord (x+y) := by
  apply Fin.ext
  exact (Core.add_mod x y).symm

theorem sub_bridge (x y : Core.Word) :
    sub32 (encodeWord x) (encodeWord y) = encodeWord (x-y) := by
  apply Fin.ext
  exact (Core.sub_mod x y).symm

theorem eq_bridge (x y : Core.Word) :
    eq32 (encodeWord x) (encodeWord y) = truth (Core.wordEq x y) := by
  simp [eq32, encodeWord, Core.wordEq, BitVec.toNat_inj]

theorem lt_bridge (x y : Core.Word) :
    ltU32 (encodeWord x) (encodeWord y) = truth (Core.wordLt x y) := rfl

theorem not_bridge (b : Bool) : eqz32 (truth b) = truth (!b) := by
  cases b <;> decide

theorem condition_bridge (b : Bool) : nonzero (truth b) = b := by
  cases b <;> decide

def admitWord (n : Nat) : Option I32 :=
  if h : n < 2 ^ 32 then some ⟨n,h⟩ else none

theorem host_word_accept (x : I32) : admitWord x.val = some x := by
  simp [admitWord, x.isLt]
theorem host_word_reject (n : Nat) (h : ¬ n < 2 ^ 32) : admitWord n = none := by
  simp [admitWord,h]

theorem max_add_wrap : add32 (bits 4294967295) (bits 1) = bits 0 := by decide
theorem zero_sub_wrap : sub32 (bits 0) (bits 1) = bits 4294967295 := by decide
theorem unsigned_high_bit : ltU32 (bits 4294967295) (bits 0) = bits 0 := by decide
theorem noncanonical_condition : nonzero (bits 4294967295) = true := by decide
theorem noncanonical_bool_rejected : decodeBool (bits 2) = none := by decide
theorem host_high_rejected : admitWord 4294967296 = none := by decide

def noLocals : Locals 0 := fun i => Fin.elim0 i
def sampleIf : Code 0 1 1 :=
  .ifOne (.single (.const (bits 7))) (.single (.const (bits 9)))

theorem branch_nonzero : top (exec sampleIf (noLocals,.push (bits 2) .nil)).2 = bits 7 := by decide
theorem branch_zero : top (exec sampleIf (noLocals,.push (bits 0) .nil)).2 = bits 9 := by decide
theorem sub_operand_order :
    top (step (.sub : Instr 0 2 1) (noLocals,.push (bits 3) (.push (bits 8) .nil))).2 =
      bits 5 := by decide

#check_failure (Instr.add : Instr 0 1 1)
#check_failure (Instr.eqz : Instr 0 0 1)
#check_failure (Instr.get (0 : Fin 1) : Instr 0 0 1)
#check_failure (Code.ifOne Code.empty Code.empty : Code 0 1 1)
#check_failure (Instr.divU : Instr 0 2 1)
#check_failure (Code.loop : Code 0 0 0)
#check_failure (Code.unreachable : Code 0 0 0)


/-! Further boundary and frame-isolation obligations. -/
theorem sub_signed_mod (x y : I32) :
    (sub32 x y).val = (((x.val : Int) - (y.val : Int)) % 4294967296).toNat := by
  change (4294967296 + x.val - y.val) % 4294967296 =
    (((x.val : Int) - (y.val : Int)) % 4294967296).toNat
  have hx : x.val < 4294967296 := x.isLt
  have hy : y.val < 4294967296 := y.isLt
  omega

theorem bool_decode_sound (x : I32) (b : Bool) (h : decodeBool x = some b) :
    BoolRep b x := by
  unfold decodeBool at h
  split at h
  next hz =>
    have hb : b = false := by simpa using h.symm
    subst b
    apply Fin.ext
    exact hz
  next hz =>
    split at h
    next ho =>
      have hb : b = true := by simpa using h.symm
      subst b
      apply Fin.ext
      exact ho
    next ho => simp at h

theorem bool_decode_reject (x : I32) (h0 : x.val ≠ 0) (h1 : x.val ≠ 1) :
    decodeBool x = none := by simp [decodeBool,h0,h1]

theorem host_word_accept_sound (n : Nat) (x : I32) (h : admitWord n = some x) :
    x.val = n := by
  unfold admitWord at h
  split at h
  next hn =>
    have he : (⟨n,hn⟩ : I32) = x := Option.some.inj h
    exact (congrArg Fin.val he).symm
  next hn => simp at h

theorem local_get_correct (i : Fin n) (l : Locals n) (s : Stack h) :
    step (.get i) (l,s) = (l,.push (l i) s) := rfl

theorem local_set_here (i : Fin n) (l : Locals n) (s : Stack h) (v : I32) :
    (step (.set i) (l,.push v s)).1 i = v := by
  simp [step,top]

theorem local_set_other (i j : Fin n) (l : Locals n) (s : Stack h) (v : I32)
    (hne : j ≠ i) : (step (.set i) (l,.push v s)).1 j = l j := by
  simp [step,hne]

theorem local_set_pops (i : Fin n) (l : Locals n) (s : Stack h) (v : I32) :
    (step (.set i) (l,.push v s)).2 = s := rfl

theorem if_zero_preserves_prefix (a b : Code n 0 0) (l : Locals n)
    (s : Stack h) (c : I32) :
    (exec (.ifZero a b) (l,.push c s)).2 = s := rfl

theorem if_one_preserves_prefix (a b : Code n 0 1) (l : Locals n)
    (s : Stack h) (c : I32) :
    pop (exec (.ifOne a b) (l,.push c s)).2 = s := rfl

theorem if_zero_selected_locals (a b : Code n 0 0) (l : Locals n)
    (s : Stack h) (c : I32) :
    (exec (.ifZero a b) (l,.push c s)).1 =
      (if nonzero c then exec a (l,.nil) else exec b (l,.nil)).1 := rfl

theorem if_one_selected_locals (a b : Code n 0 1) (l : Locals n)
    (s : Stack h) (c : I32) :
    (exec (.ifOne a b) (l,.push c s)).1 =
      (if nonzero c then exec a (l,.nil) else exec b (l,.nil)).1 := rfl

end ProofScript.Wasm1
