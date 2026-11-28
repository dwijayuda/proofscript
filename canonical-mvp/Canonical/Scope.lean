import Canonical.Semantics

namespace Canonical.Scope

-- Surface syntax for sequential, nonrecursive definitions. Variables are
-- de Bruijn indices; x and y are the current function's word parameters.
inductive Term where
  | x | y | word (n : Nat) | bool (b : Bool)
  | add (a b : Term) | mul (a b : Term) | eq (a b : Term) | lt (a b : Term)
  | ite (c a b : Term)
  | localRef (index : Nat)
  | bind (value body : Term)
  | call (index : Nat) (a b : Term)
  | readPair (index a b fallback : Term)
  | checkedPair (index a b : Term)
  | boundedLoop (count : Nat) (initial step : Term)
  deriving Repr

def substitute (left right : Expr) : Expr → Expr
  | .x => left
  | .y => right
  | .lit n => .lit n
  | .bool b => .bool b
  | .add a b => .add (substitute left right a) (substitute left right b)
  | .mul a b => .mul (substitute left right a) (substitute left right b)
  | .eq a b => .eq (substitute left right a) (substitute left right b)
  | .lt a b => .lt (substitute left right a) (substitute left right b)
  | .ite c a b =>
    .ite (substitute left right c) (substitute left right a) (substitute left right b)

theorem eval_substitute (e left right : Expr) (x y : Nat) :
    eval x y (substitute left right e) = eval (eval x y left) (eval x y right) e := by
  induction e with
  | x => exact (Nat.mod_eq_of_lt (eval_in_range left x y)).symm
  | y => exact (Nat.mod_eq_of_lt (eval_in_range right x y)).symm
  | lit n => rfl
  | bool b => rfl
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    simp [substitute, eval, ia, ib]
  | ite c a b ic ia ib => simp [substitute, eval, ic, ia, ib]

def nodes : Expr → Nat
  | .x | .y | .lit _ | .bool _ => 1
  | .add a b | .mul a b | .eq a b | .lt a b => nodes a + nodes b + 1
  | .ite c a b => nodes c + nodes a + nodes b + 1

-- Bound expansion at each source node. At a call, each already-checked
-- argument and the callee template are individually bounded.
def check (e : Expr) : Option Expr := do
  if nodes e > 512 || depth e > 64 then none else
    let _ ← infer e
    some e

theorem check_eq (e r : Expr) (h : check e = some r) : e = r := by
  unfold check at h
  split at h
  · contradiction
  · cases he : infer e <;> simp_all

structure Function where
  body : Expr
  result : Ty

def checkFunction (e : Expr) : Option Function := do
  let result ← infer e
  some ⟨e, result⟩

def readPair (index a b fallback : Expr) : Expr :=
  .ite (.eq index (.lit 0)) a (.ite (.eq index (.lit 1)) b fallback)

def runSteps (step : Nat → α → Option α) : Nat → α → Option α
  | 0, initial => some initial
  | n+1, initial => do
    let prev ← runSteps step n initial
    step n prev

theorem runSteps_refines (step : Nat → α → Option α) (model : Nat → β → Option β)
    (f : α → β) (n : Nat) (initial result : α)
    (hStep : ∀ i a b, step i a = some b → model i (f a) = some (f b))
    (h : runSteps step n initial = some result) :
    runSteps model n (f initial) = some (f result) := by
  induction n generalizing result with
  | zero => simpa [runSteps] using congrArg (Option.map f) h
  | succ n ih =>
    cases hh : runSteps step n initial with
    | none => simp [runSteps, hh] at h
    | some previous =>
      have hlast : step n previous = some result := by simpa [runSteps, hh] using h
      simp [runSteps, ih previous hh, hStep n previous result hlast]

def preserveType (ty : Ty) (m : Option Expr) : Option Expr := do
  let e ← m
  if infer e = some ty then some e else none

theorem preserveType_elim (ty : Ty) (m : Option Expr) (e : Expr)
    (h : preserveType ty m = some e) : m = some e := by
  cases hm : m with
  | none => simp [preserveType, hm] at h
  | some a =>
    simp [preserveType, hm] at h
    exact congrArg some h.2

def lower (fs : List Function) (locals : List Expr) : Term → Option Expr
  | .x => some .x
  | .y => some .y
  | .word n => check (.lit n)
  | .bool b => some (.bool b)
  | .add a b => do check (.add (← lower fs locals a) (← lower fs locals b))
  | .mul a b => do check (.mul (← lower fs locals a) (← lower fs locals b))
  | .eq a b => do check (.eq (← lower fs locals a) (← lower fs locals b))
  | .lt a b => do check (.lt (← lower fs locals a) (← lower fs locals b))
  | .ite c a b => do
    check (.ite (← lower fs locals c) (← lower fs locals a) (← lower fs locals b))
  | .localRef index => locals[index]?
  | .bind value body => do
    let e ← lower fs locals value
    lower fs (e :: locals) body
  | .call index a b => do
    let f ← fs[index]?
    let left ← lower fs locals a
    let right ← lower fs locals b
    if infer left != some .word || infer right != some .word then none else
      let result ← check (substitute left right f.body)
      if infer result == some f.result then some result else none
  | .readPair index a b fallback => do
    check (readPair (← lower fs locals index) (← lower fs locals a)
      (← lower fs locals b) (← lower fs locals fallback))
  | .checkedPair .. => none
  | .boundedLoop count initial body => do
    if count > 16 then none else
      let first ← lower fs locals initial
      let ty ← infer first
      let step n acc := preserveType ty (lower fs (acc :: .lit n :: locals) body)
      if count == 0 then
        -- Validate the loop body even if it will never run.
        let _ ← step 0 first
        some first
      else
        runSteps step count first

-- Separate source evaluation: lexical environments contain values, and
-- calling a function evaluates each argument in the caller's environment.
def denote (fs : List (Nat → Nat → Option Nat)) (locals : List Nat) (x y : Nat) :
    Term → Option Nat
  | .x => some (x % modulus)
  | .y => some (y % modulus)
  | .word n => some (n % modulus)
  | .bool b => some (bit b)
  | .add a b => do pure (((← denote fs locals x y a) + (← denote fs locals x y b)) % modulus)
  | .mul a b => do pure (((← denote fs locals x y a) * (← denote fs locals x y b)) % modulus)
  | .eq a b => do pure (bit ((← denote fs locals x y a) == (← denote fs locals x y b)))
  | .lt a b => do pure (bit ((← denote fs locals x y a) < (← denote fs locals x y b)))
  | .ite c a b => do
    let condition ← denote fs locals x y c
    if condition != 0 then denote fs locals x y a else denote fs locals x y b
  | .localRef index => locals[index]?
  | .bind value body => do
    let v ← denote fs locals x y value
    denote fs (v :: locals) x y body
  | .call index a b => do
    let f ← fs[index]?
    let left ← denote fs locals x y a
    let right ← denote fs locals x y b
    f left right
  | .readPair index a b fallback => do
    let i ← denote fs locals x y index
    if i == 0 then denote fs locals x y a
    else if i == 1 then denote fs locals x y b
    else denote fs locals x y fallback
  | .checkedPair index a b => do
    let i ← denote fs locals x y index
    if i == 0 then denote fs locals x y a
    else if i == 1 then denote fs locals x y b else none
  | .boundedLoop count initial body => do
    let first ← denote fs locals x y initial
    runSteps (fun n acc => denote fs (acc :: n % modulus :: locals) x y body) count first

def functionModels (fs : List Function) : List (Nat → Nat → Option Nat) :=
  fs.map fun f x y => some (eval x y f.body)

theorem lower_correct (t : Term) (fs : List Function) (locals : List Expr) (x y : Nat)
    (e : Expr) (h : lower fs locals t = some e) :
    denote (functionModels fs) (locals.map (eval x y)) x y t = some (eval x y e) := by
  induction t generalizing locals e with
  | x | y | bool _ => simpa [lower, denote, eval] using congrArg (Option.map (eval x y)) h
  | word n =>
    have he := check_eq _ _ h
    simp [he.symm, denote, eval]
  | localRef n =>
    simpa [lower, denote, List.getElem?_map] using congrArg (Option.map (eval x y)) h
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    cases ha : lower fs locals a <;> cases hb : lower fs locals b <;>
      simp [lower, ha, hb] at h
    rename_i aa bb
    have he := check_eq _ _ h
    simp [he.symm, denote, eval, ia _ _ ha, ib _ _ hb]
  | ite c a b ic ia ib =>
    cases hc : lower fs locals c <;> cases ha : lower fs locals a <;>
      cases hb : lower fs locals b <;> simp [lower, hc, ha, hb] at h
    rename_i cc aa bb
    have he := check_eq _ _ h
    simp [he.symm, denote, eval, ic _ _ hc, ia _ _ ha, ib _ _ hb]
    split <;> rfl
  | bind value body iv ib =>
    cases hv : lower fs locals value with
    | none => simp [lower, hv] at h
    | some v =>
      have hh : lower fs (v :: locals) body = some e := by simpa [lower, hv] using h
      simp [denote, iv _ _ hv, ← List.map_cons, ib _ _ hh]
  | call n a b ia ib =>
    cases hf : fs[n]? <;> cases ha : lower fs locals a <;> cases hb : lower fs locals b <;>
      simp [lower, hf, ha, hb] at h
    all_goals try contradiction
    rename_i f l r
    obtain ⟨_, h⟩ := h
    cases hc : check (substitute l r f.body) with
    | none => simp [hc] at h
    | some result =>
      simp [hc] at h
      obtain ⟨_, rfl⟩ := h
      have he := check_eq _ _ hc
      have hf' : (functionModels fs)[n]? = some (fun x y => some (eval x y f.body)) := by
        simp [functionModels, List.getElem?_map, hf]
      simp [denote, hf', ia _ _ ha, ib _ _ hb, ← he, eval_substitute]
  | readPair index a b fallback ii ia ib iff =>
    cases hi : lower fs locals index <;> cases ha : lower fs locals a <;>
      cases hb : lower fs locals b <;> cases hf : lower fs locals fallback <;>
      simp [lower, hi, ha, hb, hf] at h
    rename_i index' a' b' f'
    have he := check_eq _ _ h
    have modulus_zero : 0 % modulus = 0 := rfl
    have modulus_one : 1 % modulus = 1 := rfl
    simp only [← he, denote, readPair, eval, ii _ _ hi, ia _ _ ha, ib _ _ hb, iff _ _ hf,
      modulus_zero, modulus_one, Option.bind_some]
    change (if eval x y index' == 0 then some (eval x y a')
      else if eval x y index' == 1 then some (eval x y b') else some (eval x y f')) = _
    cases eval x y index' == 0 <;> cases eval x y index' == 1 <;> rfl
  | checkedPair i a b => simp [lower] at h
  | boundedLoop count initial body ii ib =>
    cases hi : lower fs locals initial with
    | none => simp [lower, hi] at h
    | some start =>
      cases ht : infer start with
      | none => simp [lower, hi, ht] at h
      | some ty =>
        let step := fun n acc => preserveType ty (lower fs (acc :: .lit n :: locals) body)
        have hs (i : Nat) (a b : Expr) (hb : step i a = some b) :
            denote (functionModels fs) (eval x y a :: i % modulus :: locals.map (eval x y))
              x y body = some (eval x y b) :=
          ib (a :: .lit i :: locals) b (preserveType_elim _ _ _ hb)
        cases count with
        | zero =>
          cases hd : step 0 start with
          | none =>
            dsimp [step] at hd
            simp [lower, hi, ht, hd] at h
          | some a =>
            dsimp [step] at hd
            have he : start = e := by simpa [lower, hi, ht, hd] using h
            simp [denote, ii _ _ hi, runSteps, he]
        | succ n =>
          have hr : runSteps step (n+1) start = some e := by
            have hw : ¬16 < n+1 := by
              intro hlt
              simp [lower, hlt] at h
            simpa [lower, hi, ht, hw, step] using h
          simp only [denote, ii _ _ hi, Option.bind_some]
          exact runSteps_refines step _ (eval x y) (n+1) start e hs hr

structure Program where
  helpers : List Term
  entry : Term

def lowerHelpers (fs : List Function) : List Term → Option (List Function)
  | [] => some fs
  | term :: rest => do
    let e ← lower fs [] term
    let f ← checkFunction e
    lowerHelpers (fs ++ [f]) rest

def sourceFunctions (fs : List (Nat → Nat → Option Nat)) :
    List Term → List (Nat → Nat → Option Nat)
  | [] => fs
  | term :: rest => sourceFunctions (fs ++ [fun x y => denote fs [] x y term]) rest

theorem helper_models (terms : List Term) (initial fs : List Function)
    (h : lowerHelpers initial terms = some fs) :
    sourceFunctions (functionModels initial) terms = functionModels fs := by
  induction terms generalizing initial with
  | nil => simpa [lowerHelpers, sourceFunctions] using congrArg (Option.map functionModels) h
  | cons term rest ih =>
    cases he : lower initial [] term with
    | none => simp [lowerHelpers, he] at h
    | some e =>
      cases ht : infer e with
      | none => simp [lowerHelpers, he, checkFunction, ht] at h
      | some ty =>
        have hrec : lowerHelpers (initial ++ [⟨e, ty⟩]) rest = some fs := by
          simpa [lowerHelpers, he, checkFunction, ht] using h
        have hm : (fun x y => denote (functionModels initial) [] x y term) =
            (fun x y => some (eval x y e)) := by
          funext x y
          exact lower_correct term initial [] x y e he
        have hmap : functionModels (initial ++ [⟨e, ty⟩]) =
            functionModels initial ++ [fun x y => some (eval x y e)] := by
          simp [functionModels, List.map_append]
        rw [sourceFunctions, hm, ← hmap]
        exact ih (initial ++ [⟨e, ty⟩]) hrec

def lowerProgram (p : Program) : Option Expr := do
  let fs ← lowerHelpers [] p.helpers
  lower fs [] p.entry

def denoteProgram (p : Program) (x y : Nat) : Option Nat :=
  denote (sourceFunctions [] p.helpers) [] x y p.entry

theorem lower_program_correct (p : Program) (x y : Nat) (e : Expr)
    (h : lowerProgram p = some e) :
    denoteProgram p x y = some (eval x y e) := by
  cases hf : lowerHelpers [] p.helpers with
  | none => simp [lowerProgram, hf] at h
  | some fs =>
    have he : lower fs [] p.entry = some e := by simpa [lowerProgram, hf] using h
    have hm := helper_models p.helpers [] fs hf
    simp only [functionModels, List.map_nil] at hm
    simpa [denoteProgram, hm] using lower_correct p.entry fs [] x y e he

theorem lowered_program_executes (p : Program) (x y : Nat) (e : Expr)
    (h : lowerProgram p = some e) :
    run x y (compile e) [] = (denoteProgram p x y).map (fun n => [n]) := by
  rw [lower_program_correct p x y e h, compile_closed]
  rfl

def take (text : String) (input : List Char) : Option (List Char) :=
  consume text.toList input

def numeral (input : List Char) : Option (Nat × List Char) := do
  let value ← parseDecimal (input.takeWhile Char.isDigit)
  some (value, input.dropWhile Char.isDigit)

def parseAtom (input : List Char) : Option (Term × List Char) :=
  match input with
  | 'x' :: tail => some (.x, tail)
  | 'y' :: tail => some (.y, tail)
  | '0' :: tail => some (.bool false, tail)
  | '1' :: tail => some (.bool true, tail)
  | _ => none

def parseBodyStep (subparse : List Char → Option (Term × List Char))
    (input : List Char) : Option (Term × List Char) :=
  let atom (name : String) (make : Nat → Term) : Option (Term × List Char) := do
    let chars ← take name input
    let (n, chars) ← numeral chars
    let tail ← take ")" chars
    some (make n, tail)
  let arg (separator : String) (chars : List Char) := do
    let (term, chars) ← subparse chars
    let tail ← take separator chars
    some (term, tail)
  let counted (name : String) (make : Nat → Term → Term → Term) :
      Option (Term × List Char) := do
    let chars ← take name input
    let (n, chars) ← numeral chars
    let chars ← take "," chars
    let (first, chars) ← arg "," chars
    let (second, tail) ← arg ")" chars
    some (make n first second, tail)
  let binary (name : String) (make : Term → Term → Term) : Option (Term × List Char) := do
    let chars ← take name input
    let (first, chars) ← arg "," chars
    let (second, tail) ← arg ")" chars
    some (make first second, tail)
  let conditional : Option (Term × List Char) := do
    let chars ← take "ite(" input
    let (test, chars) ← arg "," chars
    let (yes, chars) ← arg "," chars
    let (no, tail) ← arg ")" chars
    some (.ite test yes no, tail)
  let pair : Option (Term × List Char) := do
    let chars ← take "pairAt(" input
    let (index, chars) ← arg "," chars
    let (first, chars) ← arg "," chars
    let (second, chars) ← arg "," chars
    let (fallback, tail) ← arg ")" chars
    some (.readPair index first second fallback, tail)
  let checkedPair : Option (Term × List Char) := do
    let chars ← take "pairGet(" input
    let (index, chars) ← arg "," chars
    let (first, chars) ← arg "," chars
    let (second, tail) ← arg ")" chars
    some (.checkedPair index first second, tail)
  parseAtom input <|> atom "lit(" .word <|> atom "var(" .localRef <|>
    binary "add(" .add <|> binary "mul(" .mul <|> binary "eqw(" .eq <|>
    binary "ltw(" .lt <|> binary "let(" .bind <|> conditional <|>
    counted "call(" .call <|> counted "repeat(" .boundedLoop <|> pair <|> checkedPair

def parseBody : Nat → List Char → Option (Term × List Char)
  | 0, _ => none
  | fuel+1, chars => parseBodyStep (parseBody fuel) chars

def depth : Term → Nat
  | .x | .y | .word _ | .bool _ | .localRef _ => 1
  | .add a b | .mul a b | .eq a b | .lt a b | .bind a b | .call _ a b | .boundedLoop _ a b =>
    max (depth a) (depth b) + 1
  | .ite c a b | .checkedPair c a b => max (depth c) (max (depth a) (depth b)) + 1
  | .readPair index a b fallback =>
    max (depth index) (max (depth a) (max (depth b) (depth fallback))) + 1

def render : Term → String
  | .x => "x"
  | .y => "y"
  | .word n => "lit(" ++ toString n ++ ")"
  | .bool b => if b then "1" else "0"
  | t@(.add a b) | t@(.mul a b) | t@(.eq a b) | t@(.lt a b) | t@(.bind a b) =>
    let name := match t with
      | .add .. => "add" | .mul .. => "mul" | .eq .. => "eqw" | .lt .. => "ltw" | _ => "let"
    name ++ "(" ++ render a ++ "," ++ render b ++ ")"
  | .ite c a b => "ite(" ++ render c ++ "," ++ render a ++ "," ++ render b ++ ")"
  | .localRef n => "var(" ++ toString n ++ ")"
  | .call n a b => "call(" ++ toString n ++ "," ++ render a ++ "," ++ render b ++ ")"

  | .readPair index a b fallback =>
    "pairAt(" ++ render index ++ "," ++ render a ++ "," ++ render b ++ "," ++ render fallback ++ ")"
  | .checkedPair index a b =>
    "pairGet(" ++ render index ++ "," ++ render a ++ "," ++ render b ++ ")"
  | .boundedLoop n initial step => "repeat(" ++ toString n ++ "," ++ render initial ++ "," ++ render step ++ ")"

def signature (name : String) : String := "def " ++ name ++ "(x,y) = "

def emitDefinition (name : String) (term : Term) : String :=
  signature name ++ render term ++ "\n"

def emitDefinitions (index : Nat) (entry : Term) : List Term → String
  | [] => emitDefinition "calc" entry
  | term :: rest =>
    emitDefinition ("f" ++ toString index) term ++ emitDefinitions (index+1) entry rest

def emitProgram (p : Program) : String := emitDefinitions 0 p.entry p.helpers

def parseDefinition (name : String) (chars : List Char) : Option (Term × List Char) := do
  let body ← take (signature name) chars
  let (term, tail) ← parseBody 128 body
  let tail ← take "\n" tail
  some (term, tail)

def parseDefinitions (index : Nat) : Nat → List Char → Option Program
  | fuel, chars =>
      (do
        let (entry, []) ← parseDefinition "calc" chars | none
        some ⟨[], entry⟩) <|>
      (match fuel with
        | 0 => none
        | remaining+1 => do
          let (term, tail) ← parseDefinition ("f" ++ toString index) chars
          let p ← parseDefinitions (index+1) remaining tail
          some ⟨term :: p.helpers, p.entry⟩)

def parseProgram (source : String) : Option Program := do
  if source.length > 16384 then none else
    let p ← parseDefinitions 0 32 source.toList
    if emitProgram p == source then some p else none

def reconstruct (source : String) : Option Expr := do
  let p ← parseProgram source
  lowerProgram p

theorem accepted_program_executes (source : String) (e : Expr) (x y : Nat)
    (h : reconstruct source = some e) :
    ∃ p, parseProgram source = some p ∧
      run x y (compile e) [] = (denoteProgram p x y).map (fun n => [n]) := by
  cases hp : parseProgram source with
  | none => simp [reconstruct, hp] at h
  | some p => exact ⟨p, rfl, lowered_program_executes p x y e (by simpa [reconstruct, hp] using h)⟩

end Canonical.Scope

namespace Canonical

def reconstructSource (t : Target) (source : String) : Option Expr :=
  if let .ps := t then reconstruct t source <|> Scope.reconstruct source
  else reconstruct t source

end Canonical
