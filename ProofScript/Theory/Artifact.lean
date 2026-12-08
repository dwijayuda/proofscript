import ProofScript.Theory.Certified

namespace ProofScript.Artifact
open Certified

abbrev Bytes := List Nat
def textBytes (s : String) : Bytes := s.toUTF8.data.toList.map UInt8.toNat
def par (s : String) : String := "(" ++ s ++ ")"
def binaryText (op a b : String) : String := par (a ++ " " ++ op ++ " " ++ b)
def ident (n : Nat) : String := "x" ++ toString n

/-! Text printers operate on actual T6 target syntax, never Core.eval.
C casts and fully parenthesized expressions make the intended resolved
types and precedence explicit. C ABI assumptions are checked in the header. -/
def cTypeName : C11.CType → String
  | .bool => "_Bool"
  | .sint => "int"
  | .u32 => "uint32_t"
  | .u64 => "uint64_t"

def cCast (t : C11.CType) (s : String) : String := par (par (cTypeName t) ++ par s)
def cLit : (t : C11.CType) → C11.Value t → String
  | .bool, v => cCast .bool (toString v.val)
  | .sint, v => cCast .sint (toString v.val)
  | .u32, v => cCast .u32 (toString v.val ++ "U")
  | .u64, v => cCast .u64 (toString v.val ++ "ULL")

def cVarName : C11.Var Γ t → String
  | .here => ident (Γ.length - 1)
  | .there v => cVarName v

def cExpr : C11.Expr Γ t → String
  | .var v => cVarName v
  | .lit v => cLit _ v
  | .toBool a => cCast .bool (cExpr a)
  | .to32 a => cCast .u32 (cExpr a)
  | .to64 a => cCast .u64 (cExpr a)
  | .add32 a b => binaryText "+" (cExpr a) (cExpr b)
  | .sub32 a b => binaryText "-" (cExpr a) (cExpr b)
  | .add64 a b => binaryText "+" (cExpr a) (cExpr b)
  | .sub64 a b => binaryText "-" (cExpr a) (cExpr b)
  | .eq32 a b => binaryText "==" (cExpr a) (cExpr b)
  | .lt32 a b => binaryText "<" (cExpr a) (cExpr b)
  | .lnot a => par ("!" ++ cExpr a)

def cBody : C11.Body Γ t → String
  | .ret e => "return " ++ cExpr e ++ ";\n"
  | .local (a := a) init rest =>
      cTypeName a ++ " " ++ ident Γ.length ++ " = " ++ cExpr init ++ ";\n" ++ cBody rest
  | .branch c l r => "if (" ++ cExpr c ++ ") {\n" ++ cBody l ++ "} else {\n" ++ cBody r ++ "}\n"

def cParams : List C11.CType → List String
  | [] => []
  | t :: ts => (cTypeName t ++ " " ++ ident ts.length) :: cParams ts

def cHeader : String :=
  "#include <stdint.h>\n#include <limits.h>\n" ++
  "_Static_assert(UINT_MAX == UINT32_MAX && INT_MAX == INT32_MAX, \"ABI\");\n" ++
  "_Static_assert(_Generic((uint32_t)0, unsigned int: 1, default: 0), \"uint32 rank\");\n"

def cFile (p : C11.Body Γ t) : Bytes :=
  textBytes (cHeader ++ cTypeName t ++ " ps_run(" ++
    (if Γ.isEmpty then "void" else String.intercalate ", " (cParams Γ)) ++ ") {\n" ++ cBody p ++ "}\n")

def jLit : (t : ES2025.JType) → ES2025.Value t → String
  | .bool, b => if b then "true" else "false"
  | .word, w => toString w.val
  | .exact, z => par (toString z.val)
  | .unit, _ => "null"

def jVarName : ES2025.Var Γ t → String
  | .here => ident (Γ.length - 1)
  | .there v => jVarName v

def jExpr : ES2025.Expr Γ t → String
  | .var v => jVarName v
  | .lit v => jLit _ v
  | .plus a b => binaryText "+" (jExpr a) (jExpr b)
  | .minus a b => binaryText "-" (jExpr a) (jExpr b)
  | .asNumber a => jExpr a
  | .shiftZero a => binaryText ">>>" (jExpr a) "0"
  | .strictEq a b => binaryText "===" (jExpr a) (jExpr b)
  | .less a b => binaryText "<" (jExpr a) (jExpr b)
  | .not a => par ("!" ++ jExpr a)
  | .cond c a b => par (jExpr c ++ " ? " ++ jExpr a ++ " : " ++ jExpr b)

def jBody : ES2025.Body Γ t → String
  | .ret e => "return " ++ jExpr e ++ ";\n"
  | .bind e rest => "const " ++ ident Γ.length ++ " = " ++ jExpr e ++ ";\n" ++ jBody rest
  | .branch c l r => "if (" ++ jExpr c ++ ") {\n" ++ jBody l ++ "} else {\n" ++ jBody r ++ "}\n"

def jParams : List ES2025.JType → List String
  | [] => []
  | _ :: ts => ident ts.length :: jParams ts

def jFile (p : ES2025.Body Γ t) : Bytes :=
  textBytes ("export function ps_run(" ++ String.intercalate ", " (jParams Γ) ++ ") {\n" ++ jBody p ++ "}\n")

/-! Wasm Core 1.0 permits non-minimal LEB128 within ceil(32/7)=5 bytes.
Use fixed five-byte encodings so termination and exact size are explicit.
Unsigned last byte 0..15; signed last byte sign extends bit 31. -/
def uleb (n : Nat) : Bytes :=
  [128+n%128,128+n/128%128,128+n/16384%128,128+n/2097152%128,n/268435456%16]

def sleb (n : Nat) : Bytes :=
  [128+n%128,128+n/128%128,128+n/16384%128,128+n/2097152%128,
   if n%4294967296 < 2147483648 then n/268435456%16 else 112+n/268435456%16]

/-- Declarative five-byte subgrammar of the normative u32 LEB128 rule. -/
def U32Grammar (n : Nat) (bs : Bytes) : Prop :=
  ∃ a b c d e : Nat, a < 128 ∧ b < 128 ∧ c < 128 ∧ d < 128 ∧ e < 16 ∧
    n = a + 128*b + 16384*c + 2097152*d + 268435456*e ∧
    bs = [128+a,128+b,128+c,128+d,e]

/-- Signed grammar expresses two's complement i32 bit pattern; high unused
bits of the last byte must match bit 31. -/
def S32Grammar (n : Nat) (bs : Bytes) : Prop :=
  ∃ a b c d e : Nat, a < 128 ∧ b < 128 ∧ c < 128 ∧ d < 128 ∧ e < 16 ∧
    n = a + 128*b + 16384*c + 2097152*d + 268435456*e ∧
    bs = [128+a,128+b,128+c,128+d,if e < 8 then e else 112+e]

theorem uleb_grammar (n : Nat) (h : n < 4294967296) : U32Grammar n (uleb n) := by
  refine ⟨n%128,n/128%128,n/16384%128,n/2097152%128,n/268435456%16,?_,?_,?_,?_,?_,?_,rfl⟩ <;> omega

theorem sleb_grammar (n : Nat) (h : n < 4294967296) : S32Grammar n (sleb n) := by
  refine ⟨n%128,n/128%128,n/16384%128,n/2097152%128,n/268435456%16,?_,?_,?_,?_,?_,?_,?_⟩
  all_goals try omega
  unfold sleb
  have he : (n%4294967296 < 2147483648) ↔ n/268435456%16 < 8 := by omega
  simp [he]

theorem u32_grammar_unique {n m : Nat} {bs : Bytes} (hn : U32Grammar n bs)
    (hm : U32Grammar m bs) : n = m := by
  obtain ⟨a,b,c,d,e,_,_,_,_,_,hn,hb⟩ := hn
  obtain ⟨a',b',c',d',e',_,_,_,_,_,hm,hb'⟩ := hm
  have heq := hb.symm.trans hb'
  simp only [List.cons.injEq, Nat.add_left_cancel_iff, and_true] at heq
  obtain ⟨ha,hb,hc,hd,he⟩ := heq
  omega

def wInstr : Wasm1.Instr n h k → Bytes
  | .const v => [0x41] ++ sleb v.val
  | .get i => [0x20] ++ uleb i.val
  | .set i => [0x21] ++ uleb i.val
  | .drop => [0x1a]
  | .add => [0x6a]
  | .sub => [0x6b]
  | .eq => [0x46]
  | .ltU => [0x49]
  | .eqz => [0x45]

inductive InstrGrammar {n : Nat} : {h k : Nat} → Wasm1.Instr n h k → Bytes → Prop where
  | const (v : Wasm1.I32) (b : Bytes) : S32Grammar v.val b → InstrGrammar (.const (h := h) v) (0x41 :: b)
  | get (i : Fin n) (b : Bytes) : U32Grammar i.val b → InstrGrammar (.get (h := h) i) (0x20 :: b)
  | set (i : Fin n) (b : Bytes) : U32Grammar i.val b → InstrGrammar (.set (h := h) i) (0x21 :: b)
  | drop : InstrGrammar (.drop : Wasm1.Instr n (h+1) h) [0x1a]
  | add : InstrGrammar (.add : Wasm1.Instr n (h+2) (h+1)) [0x6a]
  | sub : InstrGrammar (.sub : Wasm1.Instr n (h+2) (h+1)) [0x6b]
  | eq : InstrGrammar (.eq : Wasm1.Instr n (h+2) (h+1)) [0x46]
  | ltU : InstrGrammar (.ltU : Wasm1.Instr n (h+2) (h+1)) [0x49]
  | eqz : InstrGrammar (.eqz : Wasm1.Instr n (h+1) (h+1)) [0x45]

theorem instr_grammar (i : Wasm1.Instr n h k) (hn : n < 4294967296) :
    InstrGrammar i (wInstr i) := by
  cases i with
  | const v => exact .const v _ (sleb_grammar v.val v.isLt)
  | get i => exact .get i _ (uleb_grammar i.val (Nat.lt_trans i.isLt hn))
  | set i => exact .set i _ (uleb_grammar i.val (Nat.lt_trans i.isLt hn))
  | drop => exact .drop
  | add => exact .add
  | sub => exact .sub
  | eq => exact .eq
  | ltU => exact .ltU
  | eqz => exact .eqz

def wCode : Wasm1.Code n h k → Bytes
  | .empty => []
  | .single i => wInstr i
  | .seq a b => wCode a ++ wCode b
  | .ifZero a b => [0x04,0x40] ++ wCode a ++ [0x05] ++ wCode b ++ [0x0b]
  | .ifOne a b => [0x04,0x7f] ++ wCode a ++ [0x05] ++ wCode b ++ [0x0b]

inductive CodeGrammar {n : Nat} : {h k : Nat} → Wasm1.Code n h k → Bytes → Prop where
  | empty : CodeGrammar (.empty : Wasm1.Code n h h) []
  | single {i : Wasm1.Instr n h k} {bs : Bytes} : InstrGrammar i bs → CodeGrammar (.single i) bs
  | seq {a : Wasm1.Code n h k} {b : Wasm1.Code n k m} {as bs : Bytes} :
      CodeGrammar a as → CodeGrammar b bs → CodeGrammar (.seq a b) (as ++ bs)
  | ifZero {a b : Wasm1.Code n 0 0} {as bs : Bytes} :
      CodeGrammar a as → CodeGrammar b bs →
      CodeGrammar (.ifZero (h := h) a b) ([0x04,0x40] ++ as ++ [0x05] ++ bs ++ [0x0b])
  | ifOne {a b : Wasm1.Code n 0 1} {as bs : Bytes} :
      CodeGrammar a as → CodeGrammar b bs →
      CodeGrammar (.ifOne (h := h) a b) ([0x04,0x7f] ++ as ++ [0x05] ++ bs ++ [0x0b])

theorem code_grammar (p : Wasm1.Code n h k) (hn : n < 4294967296) :
    CodeGrammar p (wCode p) := by
  induction p with
  | empty => exact .empty
  | single i => exact .single (instr_grammar i hn)
  | seq a b ihA ihB => exact .seq ihA ihB
  | ifZero a b ihA ihB => exact .ifZero ihA ihB
  | ifOne a b ihA ihB => exact .ifOne ihA ihB

def section (id : Nat) (payload : Bytes) : Bytes := [id] ++ uleb payload.length ++ payload

def SectionGrammar (id : Nat) (payload bs : Bytes) : Prop :=
  ∃ sz, U32Grammar payload.length sz ∧ bs = [id] ++ sz ++ payload

theorem section_grammar (id : Nat) (payload : Bytes) (h : payload.length < 4294967296) :
    SectionGrammar id payload (section id payload) :=
  ⟨uleb payload.length,uleb_grammar _ h,rfl⟩

def magic : Bytes := [0,97,115,109,1,0,0,0]
def typePayload (n k : Nat) : Bytes :=
  [1,0x60] ++ uleb n ++ List.replicate n 0x7f ++ uleb k ++ List.replicate k 0x7f
def functionPayload : Bytes := [1,0]
def exportPayload : Bytes := [1,6,112,115,95,114,117,110,0,0]
def bodyPayload (body : Bytes) : Bytes := [0] ++ body ++ [0x0b]
def codePayload (body : Bytes) : Bytes :=
  [1] ++ uleb (bodyPayload body).length ++ bodyPayload body

def moduleFits (n k : Nat) (body : Bytes) : Bool :=
  decide (n < 4294967296 ∧ k ≤ 1 ∧ (typePayload n k).length < 4294967296 ∧
    (bodyPayload body).length < 4294967296 ∧ (codePayload body).length < 4294967296)

def wFile (p : Wasm1.Code n 0 k) : Bytes :=
  magic ++ section 1 (typePayload n k) ++ section 3 functionPayload ++
    section 7 exportPayload ++ section 10 (codePayload (wCode p))

/-- Independent relational module framing, using declarative byte length
rules and actual typed instruction grammar. One function, no imports,
extra locals, other sections or custom sections; exact export ps_run. -/
def ModuleGrammar (p : Wasm1.Code n 0 k) (bs : Bytes) : Prop :=
  ∃ bn bk body size ts fs es cs : Bytes,
    k ≤ 1 ∧ U32Grammar n bn ∧ U32Grammar k bk ∧ CodeGrammar p body ∧
    U32Grammar (1 + body.length + 1) size ∧
    SectionGrammar 1 ([1,0x60] ++ bn ++ List.replicate n 0x7f ++ bk ++ List.replicate k 0x7f) ts ∧
    SectionGrammar 3 [1,0] fs ∧
    SectionGrammar 7 [1,6,112,115,95,114,117,110,0,0] es ∧
    SectionGrammar 10 ([1] ++ size ++ [0] ++ body ++ [0x0b]) cs ∧
    bs = [0,97,115,109,1,0,0,0] ++ ts ++ fs ++ es ++ cs

theorem module_grammar (p : Wasm1.Code n 0 k) (h : moduleFits n k (wCode p) = true) :
    ModuleGrammar p (wFile p) := by
  have hf := of_decide_eq_true h
  rcases hf with ⟨hn,hk,ht,hb,hc⟩
  refine ⟨uleb n,uleb k,wCode p,uleb (bodyPayload (wCode p)).length,
    section 1 (typePayload n k),section 3 functionPayload,section 7 exportPayload,
    section 10 (codePayload (wCode p)),hk,uleb_grammar n hn,uleb_grammar k (by omega),
    code_grammar p hn,?_,?_,?_,?_,?_,rfl⟩
  · simpa [bodyPayload] using uleb_grammar _ hb
  · exact section_grammar 1 _ ht
  · exact section_grammar 3 _ (by decide)
  · exact section_grammar 7 _ (by decide)
  · simpa [codePayload,bodyPayload,List.append_assoc] using section_grammar 10 _ hc

/-! Concrete canonical artifact proof path and generic byte checker. -/
inductive Target where
  | c | js | wasm
  deriving DecidableEq, Repr

def artifact (target : Target) (e : Core.Term Γ t) : Bytes :=
  match target with
  | .c => cFile (cProgram e)
  | .js => jFile (jProgram e)
  | .wasm => wFile (wProgram e)

def fits (target : Target) (e : Core.Term Γ t) : Bool :=
  match target with
  | .wasm => moduleFits Γ.length (wArity t) (wCode (wProgram e))
  | _ => true

def checkBytes (target : Target) (e : Core.Term Γ t) (bs : Bytes) : Bool :=
  fits target e && (bs == artifact target e)

theorem check_bytes_sound (target : Target) (e : Core.Term Γ t) (bs : Bytes)
    (h : checkBytes target e bs = true) : fits target e = true ∧ bs = artifact target e := by
  simpa [checkBytes, Bool.and_eq_true] using h

theorem check_bytes_complete (target : Target) (e : Core.Term Γ t)
    (h : fits target e = true) : checkBytes target e (artifact target e) = true := by
  simp [checkBytes,h]

theorem wasm_checked_grammar (e : Core.Term Γ t) (bs : Bytes)
    (h : checkBytes .wasm e bs = true) : ModuleGrammar (wProgram e) bs := by
  obtain ⟨hf,hb⟩ := check_bytes_sound .wasm e bs h
  rw [hb]
  exact module_grammar _ hf

def targetNorm (target : Target) (e : Core.Term Γ t) (env : Core.Env Γ) :=
  match target with
  | .c => cNorm e env
  | .js => jNorm e env
  | .wasm => wNorm e env

theorem target_norm_iff (target : Target) (e : Core.Term Γ t) (env : Core.Env Γ)
    (o : Theory.Outcome (Core.Val t)) :
    targetNorm target e env o ↔ o = .returned (Core.eval e env) := by
  cases target
  · exact c_norm_iff e env o
  · exact j_norm_iff e env o
  · exact w_norm_iff e env o

/-- Explicit conditional external parser boundary. Equality of emitted text
does not itself establish normative parsing/elaboration. -/
theorem c_parser_conditional (e : Core.Term Γ t) (bs : Bytes)
    (parse : Bytes → Option (C11.Body (Γ.map cTy) (cTy t)))
    (canonical : parse (cFile (cProgram e)) = some (cProgram e))
    (h : checkBytes .c e bs = true) :
    parse bs = some (cProgram e) := by
  rw [(check_bytes_sound .c e bs h).2]
  exact canonical

theorem js_parser_conditional (e : Core.Term Γ t) (bs : Bytes)
    (parse : Bytes → Option (ES2025.Body (Γ.map jTy) (jTy t)))
    (canonical : parse (jFile (jProgram e)) = some (jProgram e))
    (h : checkBytes .js e bs = true) :
    parse bs = some (jProgram e) := by
  rw [(check_bytes_sound .js e bs h).2]
  exact canonical

end ProofScript.Artifact
