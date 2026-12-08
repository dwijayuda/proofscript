import ProofScript.Shared.Block
import ProofScript.Theory.Certified

/-! I2a Wasm candidate using actual approved height-indexed Code, local.get,
local.set and ifOne. A reserved scratch suffix is reused across disjoint
scopes; no new operation, memory, host imports or Wasm version. A block
produces exactly one i32 internally (including Unit's zero sentinel).
External Unit still returns zero results. -/
namespace ProofScript.Shared.WLocal
open Core Certified Wasm1

abbrev Slots (Γ : List Ty) (n : Nat) := ∀ {t}, Var Γ t → Fin n

def extend (σ : Slots Γ n) (i : Fin n) : Slots (a :: Γ) n :=
  fun v => match v with
    | .here => i
    | .there v => σ v

def Below (σ : Slots Γ n) (base : Nat) : Prop :=
  ∀ {t} (v : Var Γ t), (σ v).val < base

def Good (σ : Slots Γ n) (env : Env Γ) (l : Locals n) : Prop :=
  ∀ {t} (v : Var Γ t), l (σ v) = wEncode t (lookup v env)

def Prefix (base : Nat) (l r : Locals n) : Prop :=
  ∀ i : Fin n, i.val < base → r i = l i

theorem good_prefix {σ : Slots Γ n} {env : Env Γ} {l r : Locals n}
    {base : Nat} (hb : Below σ base) (hg : Good σ env l) (hp : Prefix base l r) :
    Good σ env r := by
  intro t v
  exact (hp (σ v) (hb v)).trans (hg v)

theorem extend_below (σ : Slots Γ n) (i : Fin n) (h : Below σ i.val) :
    Below (extend (a := a) σ i) (i.val + 1) := by
  intro t v
  cases v with
  | here => simp [extend]
  | there v =>
    change (σ v).val < i.val + 1
    exact Nat.lt_trans (h v) (Nat.lt_succ_self i.val)

def write (l : Locals n) (i : Fin n) (v : I32) : Locals n :=
  fun j => if j = i then v else l j

theorem write_prefix (l : Locals n) (i : Fin n) (v : I32) :
    Prefix i.val l (write l i v) := by
  intro j hj
  have hn : j ≠ i := by intro he; subst j; omega
  simp [write, hn]

theorem extend_good (σ : Slots Γ n) (i : Fin n) (env : Env Γ) (l : Locals n)
    (v : Val a) (hb : Below σ i.val) (hg : Good σ env l) :
    Good (extend σ i) (.cons v env) (write l i (wEncode a v)) := by
  intro t j
  cases j with
  | here => simp [extend, write, lookup]
  | there j =>
    exact (write_prefix l i (wEncode a v) (σ j) (hb j)).trans (hg j)

def atomCode (a : Atom Γ t) (σ : Slots Γ n) (h : Nat) : Code n h (h+1) :=
  match a with
  | .var v => .single (.get (σ v))
  | .lit v => .single (.const (wEncode t v))

theorem atom_correct (a : Atom Γ t) (σ : Slots Γ n) (env : Env Γ)
    (l : Locals n) (s : Stack h) (hg : Good σ env l) :
    exec (atomCode a σ h) (l,s) = (l,.push (wEncode t (atomEval a env)) s) := by
  cases a with
  | var v => simp [atomCode, exec, step, atomEval, hg v]
  | lit v => rfl

def primCode (p : Prim Γ t) (σ : Slots Γ n) (h : Nat) : Code n h (h+1) :=
  match p with
  | .bnot a => .seq (atomCode a σ h) (.single .eqz)
  | .add a b => .seq (atomCode a σ h) (.seq (atomCode b σ (h+1)) (.single .add))
  | .sub a b => .seq (atomCode a σ h) (.seq (atomCode b σ (h+1)) (.single .sub))
  | .eqWord a b => .seq (atomCode a σ h) (.seq (atomCode b σ (h+1)) (.single .eq))
  | .ult a b => .seq (atomCode a σ h) (.seq (atomCode b σ (h+1)) (.single .ltU))

theorem prim_correct (p : Prim Γ t) (σ : Slots Γ n) (env : Env Γ)
    (l : Locals n) (s : Stack h) (hg : Good σ env l) :
    exec (primCode p σ h) (l,s) = (l,.push (wEncode t (primEval p env)) s) := by
  cases p with
  | bnot a =>
    simp only [primCode, exec, atom_correct a σ env l s hg, step, top, pop, primEval, wEncode]
    rw [not_bridge]
  | add a b =>
    simp only [primCode, exec]
    rw [atom_correct a σ env l s hg, atom_correct b σ env l _ hg]
    simp only [step, binary, top, pop, primEval, wEncode, add_bridge]
  | sub a b =>
    simp only [primCode, exec]
    rw [atom_correct a σ env l s hg, atom_correct b σ env l _ hg]
    simp only [step, binary, top, pop, primEval, wEncode, sub_bridge]
  | eqWord a b =>
    simp only [primCode, exec]
    rw [atom_correct a σ env l s hg, atom_correct b σ env l _ hg]
    simp only [step, binary, top, pop, primEval, wEncode, eq_bridge]
  | ult a b =>
    simp only [primCode, exec]
    rw [atom_correct a σ env l s hg, atom_correct b σ env l _ hg]
    simp only [step, binary, top, pop, primEval, wEncode, lt_bridge]

-- Conservative budget counts every bind in the syntax, even though disjoint
-- scopes reuse scratch indices. Both arms are compiled exactly once.
def lower (b : Block Γ t) (σ : Slots Γ n) (base : Nat)
    (room : base + binds b ≤ n) : Code n 0 1 :=
  match b with
  | .ret a => atomCode a σ 0
  | .op p => primCode p σ 0
  | .bind a b =>
    let i : Fin n := ⟨base, by simp only [binds] at room; omega⟩
    .seq (lower a σ base (by simp only [binds] at room; omega))
      (.seq (.single (.set i))
        (lower b (extend σ i) (base+1) (by simp only [binds] at room; omega)))
  | .branch c l r =>
    .seq (atomCode c σ 0)
      (.ifOne (lower l σ base (by simp only [binds] at room; omega))
        (lower r σ base (by simp only [binds] at room; omega)))
termination_by structural b

-- Strong result: the stack result is canonical, and every slot in the
-- caller's prefix is unchanged, including all live source variables.
theorem lower_correct (b : Block Γ t) (σ : Slots Γ n) (base : Nat)
    (room : base + binds b ≤ n) (env : Env Γ) (l : Locals n)
    (hb : Below σ base) (hg : Good σ env l) :
    let out := exec (lower b σ base room) (l,.nil)
    Prefix base l out.1 ∧ out.2 = .push (wEncode t (Shared.run b env)) .nil := by
  revert σ base room env l hb hg
  induction b with
  | ret a =>
    intro σ base room env l hb hg
    simp only [lower, atom_correct a σ env l .nil hg, Shared.run]
    exact ⟨fun _ _ => rfl, True.intro⟩
  | op p =>
    intro σ base room env l hb hg
    simp only [lower, prim_correct p σ env l .nil hg, Shared.run]
    exact ⟨fun _ _ => rfl, True.intro⟩
  | bind a b ihA ihB =>
    intro σ base room env l hb hg
    have ha : base + binds a ≤ n := by simp only [binds] at room; omega
    have hc : base + 1 + binds b ≤ n := by simp only [binds] at room; omega
    let i : Fin n := ⟨base, by omega⟩
    let va := Shared.run a env
    let ra := exec (lower a σ base ha) (l,.nil)
    have hA : Prefix base l ra.1 ∧ ra.2 = .push (wEncode _ va) .nil :=
      ihA σ base ha env l hb hg
    have hgA : Good σ env ra.1 := good_prefix hb hg hA.1
    have hbe : Below (extend (a := _) σ i) (base+1) := extend_below σ i hb
    have hge : Good (extend σ i) (.cons va env)
        (write ra.1 i (wEncode _ va)) := extend_good σ i env ra.1 va hb hgA
    let rb := exec (lower b (extend σ i) (base+1) hc)
      (write ra.1 i (wEncode _ va),.nil)
    have hB : Prefix (base+1) (write ra.1 i (wEncode _ va)) rb.1 ∧
        rb.2 = .push (wEncode _ (Shared.run b (.cons va env))) .nil :=
      ihB (extend σ i) (base+1) hc (.cons va env) _ hbe hge
    have hstep : step (Instr.set (h := 0) i) ra =
        (write ra.1 i (wEncode _ va), .nil) := by
      have he : ra = (ra.1, .push (wEncode _ va) .nil) :=
        Prod.ext rfl hA.2
      conv => lhs; rw [he]
      rfl
    change Prefix base l (exec (lower (.bind a b) σ base room) (l,.nil)).1 ∧ _
    simp only [lower, exec, Shared.run]
    change Prefix base l (exec (lower b (extend σ i) (base+1) hc)
      (step (.set i) ra)).1 ∧ _
    rw [hstep]
    change Prefix base l rb.1 ∧ rb.2 = _
    refine ⟨?_, hB.2⟩
    intro j hj
    exact (hB.1 j (by omega)).trans ((write_prefix ra.1 i _ j hj).trans (hA.1 j hj))
  | branch c l r ihL ihR =>
    intro σ base room env frame hb hg
    have hl : base + binds l ≤ n := by simp only [binds] at room; omega
    have hr : base + binds r ≤ n := by simp only [binds] at room; omega
    have hL := ihL σ base hl env frame hb hg
    have hR := ihR σ base hr env frame hb hg
    simp only [lower, exec, atom_correct c σ env frame .nil hg, top, pop,
      wEncode, condition_bridge, Shared.run]
    cases hc : atomEval c env with
    | false =>
      simp [attach1, hR.1, hR.2, top] <;> rfl
    | true =>
      simp [attach1, hL.1, hL.2, top] <;> rfl


-- The public function retains the original ordered input ABI. Locals
-- appended after parameters are i32, initially zero under Wasm 1.0.
def scratch (e : Term Γ t) : Nat := binds (Shared.compile e)
def frameSize (e : Term Γ t) : Nat := Γ.length + scratch e

def inputSlots (e : Term Γ t) : Slots Γ (frameSize e) :=
  fun v => ⟨(wIndex v).val, by
    have h := (wIndex v).isLt
    unfold frameSize
    omega⟩

theorem input_below (e : Term Γ t) : Below (inputSlots e) Γ.length := by
  intro s v
  exact (wIndex v).isLt

def initial (e : Term Γ t) (env : Env Γ) : Locals (frameSize e) :=
  fun i => if h : i.val < Γ.length then wEnv env ⟨i.val,h⟩ else bits 0

theorem input_good (e : Term Γ t) (env : Env Γ) :
    Good (inputSlots e) env (initial e env) := by
  intro s v
  change (if h : (wIndex v).val < Γ.length then wEnv env ⟨(wIndex v).val,h⟩
    else bits 0) = wEncode s (lookup v env)
  rw [dif_pos (wIndex v).isLt]
  exact w_lookup v env

def internal (e : Term Γ t) : Code (frameSize e) 0 1 :=
  lower (Shared.compile e) (inputSlots e) Γ.length (by rfl)

def program : (e : Term Γ t) → Code (frameSize e) 0 (wArity t) :=
  match t with
  | .unit => fun e => .seq (internal e) (.single .drop)
  | .bool => fun e => internal e
  | .word => fun e => internal e

theorem internal_correct (e : Term Γ t) (env : Env Γ) :
    let out := exec (internal e) (initial e env,.nil)
    Prefix Γ.length (initial e env) out.1 ∧
      out.2 = .push (wEncode t (Core.eval e env)) .nil := by
  have h := lower_correct (Shared.compile e) (inputSlots e) Γ.length
    (by rfl) env (initial e env) (input_below e) (input_good e env)
  simpa only [internal, Shared.compile_correct] using h

theorem program_correct (e : Term Γ t) (env : Env Γ) :
    let out := exec (program e) (initial e env,.nil)
    Prefix Γ.length (initial e env) out.1 ∧ out.2 = wResult t (Core.eval e env) := by
  have h := internal_correct e env
  cases t with
  | bool => exact h
  | word => exact h
  | unit =>
    simp only [program, exec]
    have he : exec (internal e) (initial e env,.nil) =
        ((exec (internal e) (initial e env,.nil)).1,
          .push (wEncode .unit (Core.eval e env)) .nil) :=
      Prod.ext rfl h.2
    rw [he]
    exact ⟨h.1,rfl⟩

theorem program_all_runs (e : Term Γ t) (env : Env Γ)
    (r : State (frameSize e) (wArity t))
    (h : Wasm1.Runs (program e) (initial e env,.nil) r) :
    Prefix Γ.length (initial e env) r.1 ∧ r.2 = wResult t (Core.eval e env) := by
  rw [← Wasm1.runs_sound h]
  exact program_correct e env

theorem program_defined (e : Term Γ t) (env : Env Γ) :
    ∃ r, Wasm1.Runs (program e) (initial e env,.nil) r :=
  Wasm1.runs_total _ _

theorem program_decoded (e : Term Γ t) (env : Env Γ)
    (r : State (frameSize e) (wArity t))
    (h : Wasm1.Runs (program e) (initial e env,.nil) r) :
    wDecode t r.2 = some (Core.eval e env) := by
  rw [(program_all_runs e env r h).2]
  exact w_decode_roundtrip t _

end ProofScript.Shared.WLocal
