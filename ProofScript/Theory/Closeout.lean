import ProofScript.Theory.Artifact

namespace ProofScript.Closeout
open Artifact Certified

/-! A deliberately narrow independent byte interpreter. It does not receive a
Core term, certificate, target AST, fixture name, or expected result.
One function (i32)->i32, local.get 0, i32.const (five-byte signed LEB),
i32.add or i32.sub, end. Section lengths and all remaining bytes are fixed.
This is a strict subgrammar of T7's canonical Wasm modules, not a general
Wasm parser. -/
def unaryPrefix : Bytes := [0,97,115,109,1,0,0,0,1,142,128,128,128,0,1,96,129,128,128,128,0,127,129,128,128,128,0,127,3,130,128,128,128,0,1,0,7,138,128,128,128,0,1,6,112,115,95,114,117,110,0,0,10,149,128,128,128,0,1,143,128,128,128,0,0,32,128,128,128,128,0]

def signedFive (a b c d e : Nat) : Option Wasm1.I32 :=
  if 128 ≤ a ∧ a < 256 ∧ 128 ≤ b ∧ b < 256 ∧ 128 ≤ c ∧ c < 256 ∧
     128 ≤ d ∧ d < 256 ∧ (e < 8 ∨ (120 ≤ e ∧ e < 128)) then
    some (Wasm1.bits ((a-128) + 128*(b-128) + 16384*(c-128) + 2097152*(d-128) + 268435456*(e%16)))
  else none

def unaryDecode (bs : Bytes) : Option (Wasm1.I32 × Bool) :=
  if bs.take unaryPrefix.length = unaryPrefix then
    match bs.drop unaryPrefix.length with
    | [0x41,a,b,c,d,e,0x6a,0x0b] => (signedFive a b c d e).map (fun v => (v,true))
    | [0x41,a,b,c,d,e,0x6b,0x0b] => (signedFive a b c d e).map (fun v => (v,false))
    | _ => none
  else none

def unaryRun (bs : Bytes) (x : Core.Word) : Option Core.Word :=
  (unaryDecode bs).map fun (v,add) =>
    Wasm1.decodeWord (if add then Wasm1.add32 (Wasm1.encodeWord x) v
                       else Wasm1.sub32 (Wasm1.encodeWord x) v)

theorem signedFive_roundtrip (n : Nat) (h : n < 4294967296) :
    signedFive (128+n%128) (128+n/128%128) (128+n/16384%128)
      (128+n/2097152%128)
      (if n%4294967296 < 2147483648 then n/268435456%16 else 112+n/268435456%16) =
      some (Wasm1.bits n) := by
  have hval : n = n%128 + 128*(n/128%128) + 16384*(n/16384%128) +
      2097152*(n/2097152%128) + 268435456*(n/268435456%16) := by omega
  by_cases hs : n%4294967296 < 2147483648
  · simp only [hs, ite_true, signedFive]
    have hv : 128 ≤ 128+n%128 ∧ 128+n%128 < 256 ∧
       128 ≤ 128+n/128%128 ∧ 128+n/128%128 < 256 ∧
       128 ≤ 128+n/16384%128 ∧ 128+n/16384%128 < 256 ∧
       128 ≤ 128+n/2097152%128 ∧ 128+n/2097152%128 < 256 ∧
       (n/268435456%16 < 8 ∨ (120 ≤ n/268435456%16 ∧ n/268435456%16 < 128)) := by omega
    simp only [hv, true_and, and_true, ite_true, Option.some.injEq]
    apply Fin.ext
    change _ % (2^32) = n % (2^32)
    omega
  · simp only [hs, ite_false, signedFive]
    have hv : 128 ≤ 128+n%128 ∧ 128+n%128 < 256 ∧
       128 ≤ 128+n/128%128 ∧ 128+n/128%128 < 256 ∧
       128 ≤ 128+n/16384%128 ∧ 128+n/16384%128 < 256 ∧
       128 ≤ 128+n/2097152%128 ∧ 128+n/2097152%128 < 256 ∧
       (112+n/268435456%16 < 8 ∨ (120 ≤ 112+n/268435456%16 ∧ 112+n/268435456%16 < 128)) := by omega
    simp only [hv, true_and, and_true, ite_true, Option.some.injEq]
    apply Fin.ext
    change _ % (2^32) = n % (2^32)
    omega

theorem independent_inc_decode :
    unaryDecode (bundleBytes .inc .wasm) = some (Wasm1.encodeWord 1,true) := by decide

theorem independent_inc_bytes (bs metadata : Bytes)
    (h : checkBundle .inc .wasm bs metadata = true) (x : Core.Word) :
    unaryRun bs x = some (Core.sourceInc x) := by
  rw [(bundle_sound .inc .wasm bs metadata h).2.1]
  simp only [unaryRun, independent_inc_decode, Option.map_some, ite_true]
  rw [Wasm1.add_bridge, Wasm1.word_roundtrip]
  rfl

theorem independent_wrong_opcode :
    unaryDecode (unaryPrefix ++ [0x41,129,128,128,128,0,0x6b,0x0b]) =
      some (Wasm1.encodeWord 1,false) := by decide

theorem independent_wrong_result (x : Core.Word) :
    unaryRun (unaryPrefix ++ [0x41,129,128,128,128,0,0x6b,0x0b]) x =
      some (x - 1) := by
  simp only [unaryRun, independent_wrong_opcode, Option.map_some, Bool.false_eq_true, ite_false]
  rw [Wasm1.sub_bridge, Wasm1.word_roundtrip]

theorem independent_wrong_rejected :
    checkBundle .inc .wasm (unaryPrefix ++ [0x41,129,128,128,128,0,0x6b,0x0b])
      (manifest .inc .wasm) = false := by decide

theorem independent_malformed_signed :
    unaryDecode (unaryPrefix ++ [0x41,129,128,128,128,8,0x6a,0x0b]) = none := by decide

theorem independent_trailing_rejected :
    unaryDecode (bundleBytes .inc .wasm ++ [0]) = none := by decide

/-! Counterexamples to overly broad reading of the earlier theory.
Same binary bytes can encode multiple syntactic sequence trees. -/
def emptyTree : Wasm1.Code 0 0 0 := .empty
def doubleEmpty : Wasm1.Code 0 0 0 := .seq .empty .empty

theorem different_ast_same_bytes : wFile emptyTree = wFile doubleEmpty := rfl

theorem different_ast_same_behavior (s : Wasm1.State 0 0) :
    Wasm1.exec emptyTree s = Wasm1.exec doubleEmpty s := rfl

-- C Unit and Word use the same physical input/output representation.
def unitIdentity : Core.Term [.unit] .unit := .var .here
def wordIdentity : Core.Term [.word] .word := .var .here

theorem c_bytes_not_source_type_identity :
    artifact .c unitIdentity = artifact .c wordIdentity := rfl

-- Identical source expressions can be admitted under a different proof
-- contract: byte identity alone does not identify a Lean declaration.
theorem arbitrary_parser_can_disagree :
    ∃ parse : Bytes → Option (C11.Body [.u32] .u32),
      parse (bundleBytes .inc .c) ≠ some (cProgram Core.incCore) := by
  exact ⟨fun _ => none, by simp⟩

/-! Generic positive statement for all accepted Core terms. Unlike a
fixture registry theorem, this is not tied to the six sample programs.
This only establishes grammar membership and modeled AST behavior. -/
theorem generic_artifact_contract (target : Target) (e : Core.Term Γ t) (bs : Bytes)
    (h : checkBytes target e bs = true) (env : Core.Env Γ) :
    bs = artifact target e ∧ Theory.HasBehavior (targetNorm target e env) ∧
    ∀ o, targetNorm target e env o ↔ o = .returned (Core.eval e env) := by
  exact ⟨(check_bytes_sound target e bs h).2,
    ⟨.returned (Core.eval e env), (target_norm_iff target e env _).mpr rfl⟩,
    target_norm_iff target e env⟩

theorem generic_wasm_parser_conditional (e : Core.Term Γ t) (bs : Bytes)
    (parse : Bytes → Option (Wasm1.Code Γ.length 0 (wArity t)))
    (hp : parse (artifact .wasm e) = some (wProgram e))
    (h : checkBytes .wasm e bs = true) (env : Core.Env Γ) :
    ∀ o, (∃ p, parse bs = some p ∧ normalized (Wasm1.behavior p (wEnv env,.nil))
        (fun s => wDecode t s.2) o) ↔ o = .returned (Core.eval e env) := by
  have hparse : parse bs = some (wProgram e) := (check_bytes_sound .wasm e bs h).2 ▸ hp
  intro o
  constructor
  · rintro ⟨p,hp',ho⟩
    have he := Option.some.inj (hparse.symm.trans hp')
    subst p
    exact (w_norm_iff e env o).mp ho
  · intro ho
    exact ⟨_,hparse,(w_norm_iff e env o).mpr ho⟩

/-! Concrete counterexample to unrestricted byte semantics: even valid
artifact bytes do not entail a native execution theorem without a bridge. -/
theorem native_behavior_unconstrained (x : Core.Word) :
    ∃ b : Theory.Beh (Theory.Outcome Core.Word),
      Theory.HasBehavior b ∧ ¬ Theory.ObsEq b (wNorm Core.incCore (Core.env1 x)) := by
  refine ⟨fun o => o = .error, ⟨.error,rfl⟩, ?_⟩
  intro h
  have hn := (w_norm_iff Core.incCore (Core.env1 x) .error).mp ((h .error).mp rfl)
  cases hn

end ProofScript.Closeout
