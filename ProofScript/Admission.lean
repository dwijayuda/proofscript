import Lean
import ProofScript.AdmissionContract

/-! I1b experimental admission. This metaprogram is a proof producer, not
a new proof authority. The kernel checks a theorem against the original
constant, ordered argument telescope and actual intrinsically typed term.
No artifact packaging, CLI, untrusted project execution or native claim. -/
namespace ProofScript.Admission
open Lean Meta
open ProofScript.Core

def allowedAxioms : List Name := [`propext, `Classical.choice, `Quot.sound]

def audit (n : Name) : CoreM Unit := do
  let axs ← collectAxioms n
  for ax in axs do
    unless allowedAxioms.contains ax do
      throwError "PS_AXIOM {n}: {ax}"

-- Only explicitly named definitions in the source namespace may be unfolded.
-- The pinned primitive library is a separate, documented logical boundary.
def ordinary (n : Name) : MetaM DefinitionVal := do
  let env ← getEnv
  if (Lean.Compiler.getImplementedBy? env n).isSome || Lean.isExtern env n then
    throwError "PS_EXTERNAL {n}"
  match ← getConstInfo n with
  | .defnInfo d =>
    unless d.safety == .safe && d.levelParams.isEmpty do
      throwError "PS_UNSAFE_OR_POLYMORPHIC {n}"
    return d
  | _ => throwError "PS_NOT_DEFINITION {n}"

def typeOf (e : Expr) : MetaM Ty := do
  if ← isDefEq e (mkConst ``Bool) then return .bool
  if ← isDefEq e (mkConst ``Unit) then return .unit
  if ← isDefEq e (mkConst ``Word) then return .word
  throwError "PS_TYPE {e}"

def tyExpr : Ty → Expr
  | .bool => mkConst ``Ty.bool
  | .word => mkConst ``Ty.word
  | .unit => mkConst ``Ty.unit

def ctxExpr (ts : List Ty) : MetaM Expr := mkListLit (mkConst ``Ty) (ts.map tyExpr)

-- Constructor arguments selected by binder name rather than guessed order.
-- All implicit indices are determined, and the kernel checks the application.
def indexed (n : Name) (indices : List (Name × Expr)) (args : List Expr) : MetaM Expr := do
  let info ← getConstInfo n
  forallTelescope info.type fun xs _ => do
    let mut supplied := #[]
    let mut rest := args
    for x in xs do
      let decl ← x.fvarId!.getDecl
      if let some (_,v) := indices.find? (fun p => p.1 == decl.userName) then
        supplied := supplied.push v
      else if decl.binderInfo.isExplicit then
        match rest with
        | a::as => supplied := supplied.push a; rest := as
        | [] => throwError "PS_INTERNAL missing constructor argument {n}"
      else
        throwError "PS_INTERNAL unknown index {n}: {decl.userName}"
    unless rest.isEmpty do throwError "PS_INTERNAL extra constructor arguments"
    let r := mkAppN (mkConst n) supplied
    discard <| inferType r
    return r

def term (n : Name) (Γ : List Ty) (t : Ty) (args : List Expr) (a : Ty := .unit) : MetaM Expr := do
  indexed n [(`Γ, ← ctxExpr Γ),(`t,tyExpr t),(`a,tyExpr a),(`b,tyExpr t)] args

def varIndex : (ts : List Ty) → Nat → MetaM Expr
  | [], _ => throwError "PS_SCOPE"
  | t::ts, 0 => do
    indexed ``Var.here [(`Γ,← ctxExpr ts),(`t,tyExpr t)] []
  | s::ts, i+1 => do
    let some t := ts[i]? | throwError "PS_SCOPE"
    indexed ``Var.there [(`Γ,← ctxExpr ts),(`t,tyExpr t),(`s,tyExpr s)] [← varIndex ts i]

structure Binding where
  fvar : Expr
  ty : Ty

structure Quoted where
  code : Expr
  ty : Ty
  constructors : List Name
  helpers : List Name := []

def make (n : Name) (bs : List Binding) (t : Ty) (args : List Quoted)
    (extra : List Expr := []) (a : Ty := .unit) : MetaM Quoted := do
  let code ← term n (bs.map (·.ty)) t (extra ++ args.map (·.code)) a
  return ⟨code,t,n :: args.flatMap (·.constructors),args.flatMap (·.helpers)⟩

def getName (e : Expr) : Name := e.getAppFn.constName?.getD .anonymous

-- Reject custom instances even when the expression has a familiar head.
-- The resulting entire function must additionally be definitionally equal
-- to evaluation of the typed Core term (kernel checks the generated theorem).
def checkType (q : Quoted) (t : Ty) : MetaM Unit := do
  unless q.ty == t do throwError "PS_OPERAND"

-- Closed numeric literals only, syntactically bounded (no evaluator execution).
def literalNat (e : Expr) : MetaM Nat := do
  match e with
  | .lit (.natVal n) => return n
  | _ => throwError "PS_LITERAL {e}"

-- Explicit fuel decreases on *every* recursive call, including helper
-- unfolding. Local variables are identified by FVarId, not printed names.
partial def quoteExpr (budget : IO.Ref Nat) (scope : Name) (stack : List Name) (fuel : Nat)
    (bs : List Binding) (e : Expr) : MetaM Quoted := do
  if fuel == 0 then throwError "PS_FUEL"
  let remaining ← budget.get
  if remaining == 0 then throwError "PS_NODE_LIMIT"
  budget.set (remaining-1)
  let fuel := fuel - 1
  let e := e.consumeMData
  let t ← typeOf (← inferType e)
  if e.isFVar then
    let some i := bs.findIdx? (fun b => b.fvar == e) | throwError "PS_SCOPE"
    return ⟨← term ``Term.var (bs.map (·.ty)) t [← varIndex (bs.map (·.ty)) i],
      t,[``Term.var],[]⟩
  if let .letE name type val body _ := e then
    let a ← typeOf type
    let q ← quoteExpr budget scope stack fuel bs val
    checkType q a
    -- Introduce a fresh free variable, not a reducible local let declaration.
    return ← withLocalDeclD name type fun v => do
      let r ← quoteExpr budget scope stack fuel (⟨v,a⟩::bs) (body.instantiate1 v)
      make ``Term.bind bs r.ty [q,r] [] a
  let n := getName e
  let xs := e.getAppArgs
  let arg := fun i => xs[i]!
  let child := quoteExpr budget scope stack fuel bs
  if n == ``Bool.true || n == ``Bool.false then
    return ← make ``Term.boolean bs .bool [] [e]
  if n == ``Unit.unit then return ← make ``Term.unit bs .unit []
  if n == ``OfNat.ofNat && t == .word && xs.size == 3 then
    unless getName (arg 2) == `BitVec.instOfNat do throwError "PS_INSTANCE OfNat"
    let v ← literalNat (arg 1)
    if v >= 4294967296 then throwError "PS_LITERAL_RANGE"
    return ← make ``Term.word bs .word [] [mkApp2 (mkConst ``BitVec.ofNat) (mkNatLit 32) (mkNatLit v)]
  if n == ``HAdd.hAdd || n == ``HSub.hSub then
    unless xs.size == 6 && t == .word do throwError "PS_PRIMITIVE"
    let expectedInst := if n == ``HAdd.hAdd then `instHAdd else `instHSub
    let expectedInner := if n == ``HAdd.hAdd then `BitVec.instAdd else `BitVec.instSub
    let inst := arg 3
    unless getName inst == expectedInst && getName inst.getAppArgs.back! == expectedInner do
      throwError "PS_INSTANCE {n}"
    let l ← child (arg 4)
    let r ← child (arg 5)
    checkType l .word; checkType r .word
    return ← make (if n == ``HAdd.hAdd then ``Term.add else ``Term.sub) bs .word [l,r]
  if n == ``Bool.not && xs.size == 1 then
    let q ← child (arg 0)
    checkType q .bool
    return ← make ``Term.bnot bs .bool [q]
  if n == ``ite && xs.size == 5 then
    unless getName (arg 2) == `instDecidableEqBool do throwError "PS_INSTANCE ite"
    let p := (arg 1).consumeMData
    let pa := p.getAppArgs
    unless getName p == ``Eq && pa.size == 3 && pa[2]! == mkConst ``Bool.true do
      throwError "PS_CONDITION {p}"
    let c ← child pa[1]!
    let y ← child (arg 3)
    let z ← child (arg 4)
    checkType c .bool; checkType y t; checkType z t
    return ← make ``Term.branch bs t [c,y,z]
  if n == ``Decidable.decide && xs.size == 2 then
    let p := (arg 0).consumeMData
    let pa := p.getAppArgs
    if getName p == ``Eq && pa.size == 3 then
      unless getName (arg 1) == `instDecidableEqBitVec do throwError "PS_INSTANCE eq"
      let l ← child pa[1]!
      let r ← child pa[2]!
      checkType l .word; checkType r .word
      return ← make ``Term.eqWord bs .bool [l,r]
    if getName p == ``LT.lt && pa.size == 4 then
      unless getName (arg 1) == `Nat.decLt && getName pa[1]! == `instLTNat do
        throwError "PS_INSTANCE lt"
      let l := pa[2]!
      let r := pa[3]!
      unless getName l == ``BitVec.toNat && getName r == ``BitVec.toNat do
        throwError "PS_COMPARISON"
      let a ← child l.getAppArgs.back!
      let b ← child r.getAppArgs.back!
      checkType a .word; checkType b .word
      return ← make ``Term.ult bs .bool [a,b]
    throwError "PS_DECIDE {p}"
  -- Helpers must be ordinary, monomorphic, nonrecursive and in the explicit
  -- source namespace. No general reduction of an unknown executable head.
  if n != .anonymous && scope.isPrefixOf n then
    if stack.contains n then throwError "PS_RECURSIVE {n}"
    let d ← ordinary n
    -- Require full application to scalar arguments. Validate every argument
    -- even when the helper does not use it.
    forallTelescope d.type fun ps _ => do
      unless ps.size == xs.size do throwError "PS_ARITY {n}"
      for x in ps do discard <| typeOf (← inferType x)
    let actuals ← xs.toList.mapM child
    let expanded := d.value.beta xs
    let q ← quoteExpr budget scope (n::stack) fuel bs expanded
    return {q with helpers := n::(q.helpers ++ actuals.flatMap (·.helpers))}
  throwError "PS_UNSUPPORTED {n}: {e}"

-- Record transitive constants in types and values, including proof-only
-- dependencies. Pinned library constants are included in inventory; this is
-- not yet filesystem/byte binding (I1c). Refuse unknown declarations.
partial def closure (todo : List Name) (seen : List Name := []) (fuel : Nat := 20000) :
    MetaM (List Name) := do
  match todo with
  | [] => return seen
  | n::ns =>
    if fuel == 0 then throwError "PS_CLOSURE_LIMIT"
    if seen.contains n then closure ns seen (fuel-1)
    else
      let info ← getConstInfo n
      let deps := info.type.getUsedConstants ++
        ((info.value? (allowOpaque := true)).map (·.getUsedConstants)).getD #[]
      closure (deps.toList ++ ns) (n::seen) (fuel-1)

def mkEnv (bs : List Binding) : MetaM Expr := do
  match bs with
  | [] => return mkConst ``Env.nil
  | b::rest =>
    indexed ``Env.cons [(`Γ,← ctxExpr (rest.map (·.ty))),(`t,tyExpr b.ty)]
      [b.fvar, ← mkEnv rest]


-- Exact pinned *direct* primitive names observed in the admitted elaborated
-- fragment. No prefix-based whitelist of the standard library. Instances
-- and type-level constants are checked too, not merely executable heads.
def primitiveRefs : List Name := [`BitVec, `Bool, `Unit, `Nat,
  `OfNat.ofNat, `instOfNatNat, `BitVec.instOfNat, `Unit.unit, `Bool.true, `Bool.false,
  `HAdd.hAdd, `HSub.hSub, `instHAdd, `instHSub, `BitVec.instAdd, `BitVec.instSub,
  `Bool.not, `ite, `Eq, `instDecidableEqBool, `Decidable.decide,
  `instDecidableEqBitVec, `LT.lt, `instLTNat, `BitVec.toNat, `Nat.decLt]

def checkDirect (roots : List Name) : MetaM Unit := do
  for n in roots do
    let d ← ordinary n
    for dep in d.type.getUsedConstants ++ d.value.getUsedConstants do
      unless primitiveRefs.contains dep || roots.contains dep do
        throwError "PS_DEPENDENCY {n}: {dep}"

def unpack (ts : List Ty) (p : Expr) : MetaM (Array Expr) := do
  match ts with
  | [] => return #[]
  | _::rest =>
    let a ← mkAppM ``Prod.fst #[p]
    let b ← mkAppM ``Prod.snd #[p]
    return #[a] ++ (← unpack rest b)

-- A second certificate uses the approved Core.Corresponds predicate itself.
-- Its domain has a generic kernel-proved inhabitation and encoder bijection.
def correspondence (n : Name) (q : Quoted) (ts : List Ty) : MetaM (Expr × Expr) := do
  let ctx ← ctxExpr ts
  let dom := mkApp (mkConst ``Args) ctx
  withLocalDeclD `inputs dom fun p => do
    let args ← unpack ts p
    let rhs := mkAppN (mkConst n) args
    let enc := mkApp (mkConst ``encode) ctx
    let lhs ← mkAppM ``Core.eval #[q.code,mkApp enc p]
    unless ← withTransparency .all (isDefEq lhs rhs) do
      throwError "PS_CORRESPONDENCE_PACKED {n}"
    let source ← mkLambdaFVars #[p] rhs
    let statement ← indexed ``Core.Corresponds [(`D,dom),(`Γ,ctx),(`t,tyExpr q.ty)] [source,enc,q.code]
    let proof ← mkLambdaFVars #[p] (← mkEqRefl lhs)
    return (← instantiateMVars statement, ← instantiateMVars proof)

structure Admission where
  code : Expr
  statement : Expr
  proof : Expr
  packedStatement : Expr
  packedProof : Expr
  constructors : List Name
  helpers : List Name
  deps : List Name
  signature : List Ty
  result : Ty

def admit (scope n : Name) : MetaM Admission := do
  unless scope != .anonymous && scope.isPrefixOf n do throwError "PS_NAMESPACE {n}"
  let d ← ordinary n
  audit n
  let deps ← closure [n]
  lambdaTelescope d.value fun xs body => do
    if xs.size > 16 then throwError "PS_ARITY_LIMIT"
    let bs ← xs.toList.mapM fun x => do
      let t ← typeOf (← inferType x)
      return {fvar := x, ty := t : Binding}
    let budget ← IO.mkRef (512 : Nat)
    let q ← quoteExpr budget scope [n] 128 bs body
    checkDirect (n::q.helpers)
    let enc ← mkEnv bs
    let lhs ← mkAppM ``Core.eval #[q.code,enc]
    let rhs := mkAppN (mkConst n) xs
    -- Exact named original declaration and ordered universally quantified
    -- telescope, no user-supplied theorem statement or encoder.
    let eq ← mkEq lhs rhs
    unless ← withTransparency .all (isDefEq lhs rhs) do
      throwError "PS_CORRESPONDENCE {n}"
    let proof ← mkLambdaFVars xs (← mkEqRefl lhs)
    let statement ← mkForallFVars xs eq
    let proof ← instantiateMVars proof
    let statement ← instantiateMVars statement
    unless !proof.hasMVar && !proof.hasFVar && !statement.hasMVar && !statement.hasFVar &&
        !q.code.hasMVar && !q.code.hasFVar do throwError "PS_OPEN_CERTIFICATE"
    let (packedStatement,packedProof) ← correspondence n q (bs.map (·.ty))
    unless !packedStatement.hasMVar && !packedStatement.hasFVar &&
        !packedProof.hasMVar && !packedProof.hasFVar do throwError "PS_OPEN_CERTIFICATE"
    return ⟨q.code,statement,proof,packedStatement,packedProof,q.constructors,q.helpers,deps,bs.map (·.ty),q.ty⟩

-- The theorem is added by the kernel, not evalExpr/native_decide.
-- The declared type is explicitly the generated source correspondence.
def publish (scope n cert : Name) : MetaM Admission := do
  let a ← admit scope n
  let packed := cert ++ `packed
  if (← getEnv).contains cert || (← getEnv).contains packed then throwError "PS_CERT_EXISTS {cert}"
  let before ← getEnv
  try
    addDecl (.thmDecl {name := cert, levelParams := [], type := a.statement, value := a.proof})
    audit cert
    addDecl (.thmDecl {name := packed, levelParams := [], type := a.packedStatement, value := a.packedProof})
    audit packed
    return a
  catch ex =>
    setEnv before
    throw ex

end ProofScript.Admission
