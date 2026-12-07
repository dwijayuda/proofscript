import ProofScript.Theory.Translation

/-! An actual structural translation between two toy languages.
This is not a model of Wasm, C or JavaScript. -/
namespace ProofScript.Theory.Example

abbrev Word := BitVec 32

inductive Expr where
  | input
  | lit (n : Word)
  | add (a b : Expr)
  deriving DecidableEq

def eval (x : Word) : Expr → Word
  | .input => x
  | .lit n => n
  | .add a b => eval x a + eval x b

inductive Instr where
  | input
  | push (n : Word)
  | add
  deriving DecidableEq

def run (x : Word) : List Instr → List Word → Option (List Word)
  | [], st => some st
  | .input :: k, st => run x k (x :: st)
  | .push n :: k, st => run x k (n :: st)
  | .add :: k, b :: a :: st => run x k ((a + b) :: st)
  | .add :: _, _ => none

def compile : Expr → List Instr → List Instr
  | .input, k => .input :: k
  | .lit n, k => .push n :: k
  | .add a b, k => compile a (compile b (.add :: k))

/-- A stronger continuation lemma gives correctness by structural induction. -/
theorem run_compile (e : Expr) (x : Word) (k : List Instr) (st : List Word) :
    run x (compile e k) st = run x k (eval x e :: st) := by
  induction e generalizing k st with
  | input => rfl
  | lit n => rfl
  | add a b ihA ihB =>
    simp only [compile, eval, ihA, ihB, run]

theorem compile_correct (e : Expr) (x : Word) :
    run x (compile e []) [] = some [eval x e] := by
  simpa only [run] using run_compile e x [] []

/-- Exact canonical *instruction list* checker, not an actual source-byte parser. -/
def check (e : Expr) (code : List Instr) : Bool :=
  decide (code = compile e [])

theorem check_sound (e : Expr) (code : List Instr)
    (h : check e code = true) :
    ∀ x, run x code [] = some [eval x e] := by
  have he : code = compile e [] := of_decide_eq_true h
  subst code
  exact compile_correct e

/-- The concrete source and target are connected to the abstract realization contract. -/
theorem compiled_realizes (e : Expr) :
    Realizes (fun x => eval x e)
      (fun x (o : Option (List Word)) => run x (compile e []) [] = o)
      (fun y o => o = some [y]) (fun _ => True) := by
  intro x _
  refine ⟨⟨some [eval x e], compile_correct e x⟩, ?_⟩
  intro o ho
  exact ho.symm.trans (compile_correct e x)

/-- Concrete mutation is rejected; verification uses kernel reduction, not native_decide. -/
example : check (.lit 0) [.push 1] = false := by decide
example : check (.add .input (.lit 1)) (compile (.add .input (.lit 1)) []) = true := by decide

#print axioms run_compile
#print axioms compile_correct
#print axioms check_sound
#print axioms compiled_realizes

end ProofScript.Theory.Example
