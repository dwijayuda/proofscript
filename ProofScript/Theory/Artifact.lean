import ProofScript.Theory.Certified

namespace ProofScript.Artifact
open Certified

set_option maxRecDepth 100000
set_option maxHeartbeats 2000000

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

def wSection (id : Nat) (payload : Bytes) : Bytes := [id] ++ uleb payload.length ++ payload

def SectionGrammar (id : Nat) (payload bs : Bytes) : Prop :=
  ∃ sz, U32Grammar payload.length sz ∧ bs = [id] ++ sz ++ payload

theorem section_grammar (id : Nat) (payload : Bytes) (h : payload.length < 4294967296) :
    SectionGrammar id payload (wSection id payload) :=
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
  magic ++ wSection 1 (typePayload n k) ++ wSection 3 functionPayload ++
    wSection 7 exportPayload ++ wSection 10 (codePayload (wCode p))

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
    wSection 1 (typePayload n k),wSection 3 functionPayload,wSection 7 exportPayload,
    wSection 10 (codePayload (wCode p)),hk,uleb_grammar n hn,uleb_grammar k (by omega),
    code_grammar p hn,?_,?_,?_,?_,?_,rfl⟩
  · simpa [bodyPayload, Nat.add_comm, Nat.add_left_comm, Nat.add_assoc] using uleb_grammar _ hb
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


/-! The trusted replay selection is a closed set of named source declarations,
not a caller-supplied string pretending to identify a proof. -/
structure SourceSpec where
  Γ : List Core.Ty
  t : Core.Ty
  D : Type
  source : D → Core.Val t
  input : D → Core.Env Γ
  term : Core.Term Γ t
  correspondence : Core.Corresponds source input term
  sourceId : String
  theoremId : String
  helpers : String

inductive Fixture where
  | inc | update | below | allowed | unit | nested
  deriving DecidableEq, Repr

def sourceUnit (_u : Unit) (_x : Core.Word) : Unit := ()
def unitCore : Core.Term [.unit,.word] .unit :=
  .branch (.eqWord (.var (.there .here)) (.word 0))
    (.var .here) (.bind (.word 1) .unit)

def unitEnv (p : Unit × Core.Word) : Core.Env [.unit,.word] :=
  .cons p.1 (Core.env1 p.2)

theorem unit_corresponds (p : Unit × Core.Word) :
    Core.eval unitCore (unitEnv p) = sourceUnit p.1 p.2 := by
  cases p.1
  simp [unitCore,unitEnv,Core.eval,Core.lookup,Core.env1,sourceUnit]

def sourceNested (x y : Core.Word) : Core.Word :=
  (if !(Core.wordEq x y) then x-y else 7) + (2+x)

def nestedCore : Core.Term [.word,.word] .word :=
  .add (.bind .unit
    (.branch (.bnot (.eqWord (.var (.there .here)) (.var (.there (.there .here)))))
      (.sub (.var (.there .here)) (.var (.there (.there .here)))) (.word 7)))
    (.bind (.word 2) (.add (.var .here) (.var (.there .here))))

theorem nested_corresponds (x y : Core.Word) :
    Core.eval nestedCore (Core.env2 x y) = sourceNested x y := by
  simp [nestedCore,Core.env2,Core.eval,Core.lookup,sourceNested]

def spec : Fixture → SourceSpec
  | .inc => ⟨[.word],.word,Core.Word,Core.sourceInc,Core.env1,Core.incCore,
      Core.inc_certificate,"ProofScript.Core.sourceInc","ProofScript.Core.inc_certificate","none"⟩
  | .update => ⟨[.word,.word],.word,Core.Word × Core.Word,
      fun p => Core.sourceUpdate p.1 p.2,fun p => Core.env2 p.1 p.2,Core.updateCore,
      Core.update_certificate,"ProofScript.Core.sourceUpdate","ProofScript.Core.update_certificate",
      "ProofScript.Core.sourceInc,ProofScript.Core.sourceBelow"⟩
  | .below => ⟨[.word,.word],.bool,Core.Word × Core.Word,
      fun p => Core.sourceBelow p.1 p.2,fun p => Core.env2 p.1 p.2,Core.belowCore,
      fun p => Core.below_corresponds p.1 p.2,"ProofScript.Core.sourceBelow","ProofScript.Core.below_corresponds","none"⟩
  | .allowed => ⟨[.bool,.word,.word],.bool,Bool × Core.Word × Core.Word,
      fun p => Core.sourceAllowed p.1 p.2.1 p.2.2,fun p => Core.env3 p.1 p.2.1 p.2.2,Core.allowedCore,
      fun p => Core.allowed_corresponds p.1 p.2.1 p.2.2,
      "ProofScript.Core.sourceAllowed","ProofScript.Core.allowed_corresponds","ProofScript.Core.sourceBelow"⟩
  | .unit => ⟨[.unit,.word],.unit,Unit × Core.Word,fun p => sourceUnit p.1 p.2,
      unitEnv,unitCore,unit_corresponds,"ProofScript.Artifact.sourceUnit","ProofScript.Artifact.unit_corresponds","none"⟩
  | .nested => ⟨[.word,.word],.word,Core.Word × Core.Word,
      fun p => sourceNested p.1 p.2,fun p => Core.env2 p.1 p.2,nestedCore,
      fun p => nested_corresponds p.1 p.2,
      "ProofScript.Artifact.sourceNested","ProofScript.Artifact.nested_corresponds","ProofScript.Core.wordEq"⟩

def fixtureName : Fixture → String
  | .inc => "inc"
  | .update => "update"
  | .below => "below"
  | .allowed => "allowed"
  | .unit => "unit"
  | .nested => "nested"

def targetName : Target → String
  | .c => "c"
  | .js => "js"
  | .wasm => "wasm"

def typeName : Core.Ty → String
  | .word => "word"
  | .bool => "bool"
  | .unit => "unit"

def baseline : String := "9f5967e956d186d39732c4e97c53f59f6d078ca3"

def closure : List (String × String) :=
  [("ProofScript/Theory/C11.lean","135cc5a0297728f35e48e455155e02da46e86f67"),
   ("ProofScript/Theory/Certified.lean","e7bb776ee8be4120ec59980a0f7070334bf5f130"),
   ("ProofScript/Theory/Core.lean","2baa85b5fa40f8cbebd64f413432ee15f15f56b8"),
   ("ProofScript/Theory/ES2025.lean","57631f385366c1b819fd0720cf090d566b2aaa5f"),
   ("ProofScript/Theory/Example.lean","4466cd34a4ef79eb506b3f58d203afd43e9f10ce"),
   ("ProofScript/Theory/Foundation.lean","b178ce02b15d92799b2d067ae75f879d104990cc"),
   ("ProofScript/Theory/Translation.lean","6f2777b7f518f3c16d388f666a6065160cebb168"),
   ("ProofScript/Theory/Wasm1.lean","08db54d1456ca37d0cbb1a776a432e41c8d215c4"),
   ("lakefile.toml","0298b69bb9c4565a798762f0283d03e241be7f1b"),
   ("lean-toolchain","00f848359b1cdaf7c12cd6b7acc5b4364752e154")]

def profile : Target → String
  | .c => "c11; flags=-std=c11 -Wall -Wextra -pedantic -O0|-O2; harness-linking=-Dps_run=ps_<fixture>; ABI=uint32_t unsigned int, int32, _Bool 0/1, Unit u32 zero; headers=stdint.h,limits.h; assumptions=standard headers,faithful parser/compiler,canonical inputs,sufficient resources"
  | .js => "es2025; flags=ES module default|--jitless; ABI=Number u32, Boolean, null Unit; assumptions=faithful parser/engine,exact Number,canonical inputs,sufficient resources"
  | .wasm => "wasm-core-1.0-2019; flags=default|--liftoff-only|--no-liftoff; ABI=i32 Word and Bool 0/1,Unit input zero and no result; assumptions=valid instantiation,faithful engine,canonical inputs,sufficient resources"

def manifest (f : Fixture) (t : Target) : Bytes :=
  let s := spec f
  textBytes ("ProofScript T7 canonical bundle v1\n" ++
    "baseline=" ++ baseline ++ "\nfixture=" ++ fixtureName f ++ "\ntarget=" ++ targetName t ++
    "\nsource=" ++ s.sourceId ++ "\ntheorem=" ++ s.theoremId ++ "\nhelpers=" ++ s.helpers ++
    "\nargs=" ++ String.intercalate "," (s.Γ.map typeName) ++ "\nresult=" ++ typeName s.t ++
    "\nexport=ps_run\nprofile=" ++ profile t ++
    "\ntrusted-new-module=ProofScript/Theory/Artifact.lean (revision.txt binds reviewed replay revision)\n" ++
    String.intercalate "\n" (closure.map fun p => "closure=" ++ p.1 ++ " " ++ p.2) ++ "\n")

def bundleBytes (f : Fixture) (t : Target) : Bytes := artifact t (spec f).term

def checkBundle (f : Fixture) (t : Target) (bs metadata : Bytes) : Bool :=
  checkBytes t (spec f).term bs && (metadata == manifest f t)

theorem bundle_sound (f : Fixture) (t : Target) (bs metadata : Bytes)
    (h : checkBundle f t bs metadata = true) :
    fits t (spec f).term = true ∧ bs = bundleBytes f t ∧ metadata = manifest f t := by
  have he : checkBytes t (spec f).term bs = true ∧ metadata = manifest f t := by
    simpa [checkBundle, Bool.and_eq_true] using h
  obtain ⟨hf,hb⟩ := check_bytes_sound _ _ _ he.1
  exact ⟨hf,hb,he.2⟩

theorem bundle_complete (f : Fixture) (t : Target)
    (h : fits t (spec f).term = true) :
    checkBundle f t (bundleBytes f t) (manifest f t) = true := by
  simp [checkBundle,bundleBytes,check_bytes_complete _ _ h]

theorem bundle_wasm_grammar (f : Fixture) (bs metadata : Bytes)
    (h : checkBundle f .wasm bs metadata = true) :
    ModuleGrammar (wProgram (spec f).term) bs := by
  obtain ⟨hf,hb,_⟩ := bundle_sound f .wasm bs metadata h
  rw [hb]
  exact module_grammar _ hf

/-- Mathematical byte semantics for the canonical Wasm grammar with the
approved AST supplied by the certificate. No claim about other valid modules
or uniqueness of arbitrary external parsing. -/
def wasmByteBehavior (f : Fixture) (bs : Bytes) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) : Prop :=
  ModuleGrammar (wProgram (spec f).term) bs ∧ wNorm (spec f).term ((spec f).input d) o

theorem wasm_bundle_end_to_end (f : Fixture) (bs metadata : Bytes)
    (h : checkBundle f .wasm bs metadata = true) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) :
    wasmByteBehavior f bs d o ↔ o = .returned ((spec f).source d) := by
  have hg := bundle_wasm_grammar f bs metadata h
  have hn := w_norm_iff (spec f).term ((spec f).input d) o
  rw [(spec f).correspondence d] at hn
  exact ⟨fun ho => hn.mp ho.2,fun ho => ⟨hg,hn.mpr ho⟩⟩

/-- For either textual language, external parser agreement is an explicit
hypothesis. This is not a proof of the external parser. -/
theorem c_bundle_end_to_end (f : Fixture) (bs metadata : Bytes)
    (parse : Bytes → Option (C11.Body ((spec f).Γ.map cTy) (cTy (spec f).t)))
    (hp : parse (bundleBytes f .c) = some (cProgram (spec f).term))
    (h : checkBundle f .c bs metadata = true) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) :
    (∃ p, parse bs = some p ∧ normalized (C11.behavior p (cEnv ((spec f).input d))) (cDecode (spec f).t) o) ↔
      o = .returned ((spec f).source d) := by
  have he := (bundle_sound f .c bs metadata h).2.1
  have hparse : parse bs = some (cProgram (spec f).term) := he ▸ hp
  have hn := c_norm_iff (spec f).term ((spec f).input d) o
  rw [(spec f).correspondence d] at hn
  constructor
  · rintro ⟨p,hp',ho⟩
    have eqp := Option.some.inj (hparse.symm.trans hp')
    subst p
    exact hn.mp ho
  · intro ho
    exact ⟨_,hparse,hn.mpr ho⟩

theorem js_bundle_end_to_end (f : Fixture) (bs metadata : Bytes)
    (parse : Bytes → Option (ES2025.Body ((spec f).Γ.map jTy) (jTy (spec f).t)))
    (hp : parse (bundleBytes f .js) = some (jProgram (spec f).term))
    (h : checkBundle f .js bs metadata = true) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) :
    (∃ p, parse bs = some p ∧ normalized (ES2025.behavior p (jEnv ((spec f).input d))) (jDecode (spec f).t) o) ↔
      o = .returned ((spec f).source d) := by
  have he := (bundle_sound f .js bs metadata h).2.1
  have hparse : parse bs = some (jProgram (spec f).term) := he ▸ hp
  have hn := j_norm_iff (spec f).term ((spec f).input d) o
  rw [(spec f).correspondence d] at hn
  constructor
  · rintro ⟨p,hp',ho⟩
    have eqp := Option.some.inj (hparse.symm.trans hp')
    subst p
    exact hn.mp ho
  · intro ho
    exact ⟨_,hparse,hn.mpr ho⟩

theorem bytes_mutation_rejected (f : Fixture) (t : Target) (bs metadata : Bytes)
    (h : bs ≠ bundleBytes f t) : checkBundle f t bs metadata = false := by
  cases he : checkBundle f t bs metadata
  · rfl
  · exact False.elim (h (bundle_sound f t bs metadata he).2.1)

theorem manifest_mutation_rejected (f : Fixture) (t : Target) (bs metadata : Bytes)
    (h : metadata ≠ manifest f t) : checkBundle f t bs metadata = false := by
  cases he : checkBundle f t bs metadata
  · rfl
  · exact False.elim (h (bundle_sound f t bs metadata he).2.2)

theorem wrong_source_manifest_rejected :
    checkBundle .inc .wasm (bundleBytes .inc .wasm) (manifest .update .wasm) = false := by decide

theorem appended_byte_rejected :
    checkBundle .inc .wasm (bundleBytes .inc .wasm ++ [0]) (manifest .inc .wasm) = false := by decide

theorem inc_wasm_canonical :
    checkBundle .inc .wasm (bundleBytes .inc .wasm) (manifest .inc .wasm) = true := by decide

theorem inc_wasm_property (bs metadata : Bytes) (h : checkBundle .inc .wasm bs metadata = true)
    (x : Core.Word) (o : Theory.Outcome Core.Word) :
    wasmByteBehavior .inc bs x o ↔ o = .returned (x+1) :=
  wasm_bundle_end_to_end .inc bs metadata h x o


/-! Declarative canonical text grammar. This relation is independent of the
recursive printer, while sharing the primitive numeral/name spelling helpers.
It is not a proof of a general external language parser or elaborator. -/
inductive CExprGrammar : {Γ : List C11.CType} → {t : C11.CType} → C11.Expr Γ t → String → Prop where
  | var (v : C11.Var Γ t) : CExprGrammar (.var v) (cVarName v)
  | lit (v : C11.Value t) : CExprGrammar (.lit v) (cLit t v)
  | toBool {a : C11.Expr Γ a} {s : String} : CExprGrammar a s → CExprGrammar (.toBool a) (cCast .bool s)
  | to32 {a : C11.Expr Γ a} {s : String} : CExprGrammar a s → CExprGrammar (.to32 a) (cCast .u32 s)
  | to64 {a : C11.Expr Γ a} {s : String} : CExprGrammar a s → CExprGrammar (.to64 a) (cCast .u64 s)
  | lnot {a : C11.Expr Γ a} {s : String} : CExprGrammar a s → CExprGrammar (.lnot a) (par ("!" ++ s))
  | add32 {a b : C11.Expr Γ .u32} {s u : String} : CExprGrammar a s → CExprGrammar b u → CExprGrammar (.add32 a b) (binaryText "+" s u)
  | sub32 {a b : C11.Expr Γ .u32} {s u : String} : CExprGrammar a s → CExprGrammar b u → CExprGrammar (.sub32 a b) (binaryText "-" s u)
  | add64 {a b : C11.Expr Γ .u64} {s u : String} : CExprGrammar a s → CExprGrammar b u → CExprGrammar (.add64 a b) (binaryText "+" s u)
  | sub64 {a b : C11.Expr Γ .u64} {s u : String} : CExprGrammar a s → CExprGrammar b u → CExprGrammar (.sub64 a b) (binaryText "-" s u)
  | eq32 {a b : C11.Expr Γ .u32} {s u : String} : CExprGrammar a s → CExprGrammar b u → CExprGrammar (.eq32 a b) (binaryText "==" s u)
  | lt32 {a b : C11.Expr Γ .u32} {s u : String} : CExprGrammar a s → CExprGrammar b u → CExprGrammar (.lt32 a b) (binaryText "<" s u)

theorem c_expr_grammar (e : C11.Expr Γ t) : CExprGrammar e (cExpr e) := by
  induction e with
  | var v => exact .var v
  | lit v => exact .lit v
  | toBool a ih => exact .toBool ih
  | to32 a ih => exact .to32 ih
  | to64 a ih => exact .to64 ih
  | lnot a ih => exact .lnot ih
  | add32 a b ihA ihB => exact .add32 ihA ihB
  | sub32 a b ihA ihB => exact .sub32 ihA ihB
  | add64 a b ihA ihB => exact .add64 ihA ihB
  | sub64 a b ihA ihB => exact .sub64 ihA ihB
  | eq32 a b ihA ihB => exact .eq32 ihA ihB
  | lt32 a b ihA ihB => exact .lt32 ihA ihB

inductive CBodyGrammar : {Γ : List C11.CType} → {t : C11.CType} → C11.Body Γ t → String → Prop where
  | ret {e : C11.Expr Γ t} {s : String} : CExprGrammar e s → CBodyGrammar (.ret e) ("return " ++ s ++ ";\n")
  | local {e : C11.Expr Γ a} {rest : C11.Body (a :: Γ) t} {s u : String} :
    CExprGrammar e s → CBodyGrammar rest u → CBodyGrammar (.local e rest)
      (cTypeName a ++ " " ++ ident Γ.length ++ " = " ++ s ++ ";\n" ++ u)
  | branch {c : C11.Expr Γ a} {l r : C11.Body Γ t} {s u v : String} :
    CExprGrammar c s → CBodyGrammar l u → CBodyGrammar r v →
    CBodyGrammar (.branch c l r) ("if (" ++ s ++ ") {\n" ++ u ++ "} else {\n" ++ v ++ "}\n")

theorem c_body_grammar (p : C11.Body Γ t) : CBodyGrammar p (cBody p) := by
  induction p with
  | ret e => exact .ret (c_expr_grammar e)
  | «local» e rest ih => exact .local (c_expr_grammar e) ih
  | branch c l r ihL ihR => exact .branch (c_expr_grammar c) ihL ihR

def CFileGrammar (p : C11.Body Γ t) (bs : Bytes) : Prop :=
  ∃ s, CBodyGrammar p s ∧ bs = textBytes (cHeader ++ cTypeName t ++ " ps_run(" ++ (if Γ.isEmpty then "void" else String.intercalate ", " (cParams Γ)) ++ ") {\n" ++ s ++ "}\n")

theorem c_file_grammar (p : C11.Body Γ t) : CFileGrammar p (cFile p) :=
  ⟨cBody p,c_body_grammar p,rfl⟩

theorem c_bundle_text_grammar (f : Fixture) (bs metadata : Bytes)
    (h : checkBundle f .c bs metadata = true) : CFileGrammar (cProgram (spec f).term) bs := by
  rw [(bundle_sound f .c bs metadata h).2.1]
  exact c_file_grammar _

def cTextBehavior (f : Fixture) (bs : Bytes) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) : Prop :=
  CFileGrammar (cProgram (spec f).term) bs ∧ cNorm (spec f).term ((spec f).input d) o

theorem c_bundle_text_end_to_end (f : Fixture) (bs metadata : Bytes)
    (h : checkBundle f .c bs metadata = true) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) :
    cTextBehavior f bs d o ↔ o = .returned ((spec f).source d) := by
  have hg := c_bundle_text_grammar f bs metadata h
  have hn := c_norm_iff (spec f).term ((spec f).input d) o
  rw [(spec f).correspondence d] at hn
  exact ⟨fun ho => hn.mp ho.2, fun ho => ⟨hg,hn.mpr ho⟩⟩

/-! Declarative canonical text grammar. This relation is independent of the
recursive printer, while sharing the primitive numeral/name spelling helpers.
It is not a proof of a general external language parser or elaborator. -/
inductive JExprGrammar : {Γ : List ES2025.JType} → {t : ES2025.JType} → ES2025.Expr Γ t → String → Prop where
  | var (v : ES2025.Var Γ t) : JExprGrammar (.var v) (jVarName v)
  | lit (v : ES2025.Value t) : JExprGrammar (.lit v) (jLit t v)
  | asNumber {a : ES2025.Expr Γ .word} {s : String} : JExprGrammar a s → JExprGrammar (.asNumber a) (s)
  | shiftZero {a : ES2025.Expr Γ .exact} {s : String} : JExprGrammar a s → JExprGrammar (.shiftZero a) (binaryText ">>>" s "0")
  | not {a : ES2025.Expr Γ .bool} {s : String} : JExprGrammar a s → JExprGrammar (.not a) (par ("!" ++ s))
  | plus {a b : ES2025.Expr Γ .word} {s u : String} : JExprGrammar a s → JExprGrammar b u → JExprGrammar (.plus a b) (binaryText "+" s u)
  | minus {a b : ES2025.Expr Γ .word} {s u : String} : JExprGrammar a s → JExprGrammar b u → JExprGrammar (.minus a b) (binaryText "-" s u)
  | strictEq {a b : ES2025.Expr Γ .word} {s u : String} : JExprGrammar a s → JExprGrammar b u → JExprGrammar (.strictEq a b) (binaryText "===" s u)
  | less {a b : ES2025.Expr Γ .word} {s u : String} : JExprGrammar a s → JExprGrammar b u → JExprGrammar (.less a b) (binaryText "<" s u)
  | cond {c : ES2025.Expr Γ .bool} {a b : ES2025.Expr Γ t} {s u v : String} : JExprGrammar c s → JExprGrammar a u → JExprGrammar b v → JExprGrammar (.cond c a b) (par (s ++ " ? " ++ u ++ " : " ++ v))

theorem j_expr_grammar (e : ES2025.Expr Γ t) : JExprGrammar e (jExpr e) := by
  induction e with
  | var v => exact .var v
  | lit v => exact .lit v
  | asNumber a ih => exact .asNumber ih
  | shiftZero a ih => exact .shiftZero ih
  | not a ih => exact .not ih
  | plus a b ihA ihB => exact .plus ihA ihB
  | minus a b ihA ihB => exact .minus ihA ihB
  | strictEq a b ihA ihB => exact .strictEq ihA ihB
  | less a b ihA ihB => exact .less ihA ihB
  | cond c a b ihC ihA ihB => exact .cond ihC ihA ihB

inductive JBodyGrammar : {Γ : List ES2025.JType} → {t : ES2025.JType} → ES2025.Body Γ t → String → Prop where
  | ret {e : ES2025.Expr Γ t} {s : String} : JExprGrammar e s → JBodyGrammar (.ret e) ("return " ++ s ++ ";\n")
  | bind {e : ES2025.Expr Γ a} {rest : ES2025.Body (a :: Γ) t} {s u : String} :
    JExprGrammar e s → JBodyGrammar rest u → JBodyGrammar (.bind e rest)
      ("const " ++ ident Γ.length ++ " = " ++ s ++ ";\n" ++ u)
  | branch {c : ES2025.Expr Γ .bool} {l r : ES2025.Body Γ t} {s u v : String} :
    JExprGrammar c s → JBodyGrammar l u → JBodyGrammar r v →
    JBodyGrammar (.branch c l r) ("if (" ++ s ++ ") {\n" ++ u ++ "} else {\n" ++ v ++ "}\n")

theorem j_body_grammar (p : ES2025.Body Γ t) : JBodyGrammar p (jBody p) := by
  induction p with
  | ret e => exact .ret (j_expr_grammar e)
  | bind e rest ih => exact .bind (j_expr_grammar e) ih
  | branch c l r ihL ihR => exact .branch (j_expr_grammar c) ihL ihR

def JFileGrammar (p : ES2025.Body Γ t) (bs : Bytes) : Prop :=
  ∃ s, JBodyGrammar p s ∧ bs = textBytes ("export function ps_run(" ++ String.intercalate ", " (jParams Γ) ++ ") {\n" ++ s ++ "}\n")

theorem j_file_grammar (p : ES2025.Body Γ t) : JFileGrammar p (jFile p) :=
  ⟨jBody p,j_body_grammar p,rfl⟩

theorem j_bundle_text_grammar (f : Fixture) (bs metadata : Bytes)
    (h : checkBundle f .js bs metadata = true) : JFileGrammar (jProgram (spec f).term) bs := by
  rw [(bundle_sound f .js bs metadata h).2.1]
  exact j_file_grammar _

def jTextBehavior (f : Fixture) (bs : Bytes) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) : Prop :=
  JFileGrammar (jProgram (spec f).term) bs ∧ jNorm (spec f).term ((spec f).input d) o

theorem j_bundle_text_end_to_end (f : Fixture) (bs metadata : Bytes)
    (h : checkBundle f .js bs metadata = true) (d : (spec f).D)
    (o : Theory.Outcome (Core.Val (spec f).t)) :
    jTextBehavior f bs d o ↔ o = .returned ((spec f).source d) := by
  have hg := j_bundle_text_grammar f bs metadata h
  have hn := j_norm_iff (spec f).term ((spec f).input d) o
  rw [(spec f).correspondence d] at hn
  exact ⟨fun ho => hn.mp ho.2, fun ho => ⟨hg,hn.mpr ho⟩⟩

end ProofScript.Artifact
