import ProofScript.Shared.WLocal
import ProofScript.Theory.Artifact

/-! Candidate canonical Wasm framing with separate parameter count and
additional locals. Reuse previously proved instruction and LEB grammars.
No memory, imports, new opcodes or non-MVP multiple results. -/
namespace ProofScript.Shared.WArtifact
open Core Certified Artifact WLocal

-- One canonical i32 local group if scratch is nonzero, none otherwise.
def localPayload (locals : Nat) : Bytes :=
  if locals = 0 then [0] else [1] ++ uleb locals ++ [0x7f]

def localGrammar (locals : Nat) (bs : Bytes) : Prop :=
  (locals = 0 ∧ bs = [0]) ∨
    (0 < locals ∧ ∃ n, U32Grammar locals n ∧ bs = [1] ++ n ++ [0x7f])

theorem local_grammar (locals : Nat) (h : locals < 4294967296) :
    localGrammar locals (localPayload locals) := by
  by_cases hz : locals = 0
  · exact Or.inl ⟨hz, by simp [localPayload,hz]⟩
  · exact Or.inr ⟨Nat.pos_of_ne_zero hz,uleb locals,uleb_grammar _ h,
      by simp [localPayload,hz]⟩

def bodyPayload (locals : Nat) (body : Bytes) : Bytes :=
  localPayload locals ++ body ++ [0x0b]

def codePayload (locals : Nat) (body : Bytes) : Bytes :=
  [1] ++ uleb (bodyPayload locals body).length ++ bodyPayload locals body

def file (p : Wasm1.Code (params+locals) 0 k) : Bytes :=
  magic ++ wSection 1 (typePayload params k) ++ wSection 3 functionPayload ++
    wSection 7 exportPayload ++ wSection 10 (codePayload locals (wCode p))

def fits (params locals k : Nat) (body : Bytes) : Bool :=
  decide (params+locals < 4294967296 ∧ k ≤ 1 ∧
    (typePayload params k).length < 4294967296 ∧
    (bodyPayload locals body).length < 4294967296 ∧
    (codePayload locals body).length < 4294967296)

def ModuleGrammar (p : Wasm1.Code (params+locals) 0 k) (bs : Bytes) : Prop :=
  ∃ bn bk ls body size ts fs es cs : Bytes,
    k ≤ 1 ∧ U32Grammar params bn ∧ U32Grammar k bk ∧
    localGrammar locals ls ∧ CodeGrammar p body ∧
    U32Grammar (ls.length + body.length + 1) size ∧
    SectionGrammar 1 ([1,0x60] ++ bn ++ List.replicate params 0x7f ++ bk ++ List.replicate k 0x7f) ts ∧
    SectionGrammar 3 [1,0] fs ∧
    SectionGrammar 7 [1,6,112,115,95,114,117,110,0,0] es ∧
    SectionGrammar 10 ([1] ++ size ++ ls ++ body ++ [0x0b]) cs ∧
    bs = [0,97,115,109,1,0,0,0] ++ ts ++ fs ++ es ++ cs

theorem module_grammar (p : Wasm1.Code (params+locals) 0 k)
    (h : fits params locals k (wCode p) = true) : ModuleGrammar (params := params) (locals := locals) p
      (file (params := params) (locals := locals) p) := by
  have hf := of_decide_eq_true h
  rcases hf with ⟨hn,hk,ht,hb,hc⟩
  refine ⟨uleb params,uleb k,localPayload locals,wCode p,
    uleb (bodyPayload locals (wCode p)).length,
    wSection 1 (typePayload params k),wSection 3 functionPayload,
    wSection 7 exportPayload,wSection 10 (codePayload locals (wCode p)),hk,
    uleb_grammar params (by omega),uleb_grammar k (by omega),
    local_grammar locals (by omega),code_grammar p hn,?_,?_,?_,?_,?_,rfl⟩
  · simpa [bodyPayload, Nat.add_assoc] using uleb_grammar _ hb
  · exact section_grammar 1 _ ht
  · exact section_grammar 3 _ (by decide)
  · exact section_grammar 7 _ (by decide)
  · simpa [codePayload,bodyPayload,List.append_assoc] using section_grammar 10 _ hc

def bytes (e : Term Γ t) : Bytes :=
  file (params := Γ.length) (locals := scratch e) (program e)

-- The old preflight is not used, and the existing old verifier is untouched.
-- Short circuit before constructing target syntax for over-budget Core.
def checkBytes (e : Term Γ t) (observed : Bytes) : Bool :=
  if Shared.preflight e then
    fits Γ.length (scratch e) (wArity t) (wCode (program e)) &&
      observed.length <= 65536 && observed == bytes e
  else false

theorem check_sound (e : Term Γ t) (observed : Bytes) (h : checkBytes e observed = true) :
    Shared.preflight e = true ∧
      ModuleGrammar (params := Γ.length) (locals := scratch e) (program e) observed ∧
      observed = bytes e := by
  unfold checkBytes at h
  split at h
  · rename_i hp
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    have he : observed = bytes e := h.2
    refine ⟨hp,?_,he⟩
    rw [he]
    exact module_grammar (params := Γ.length) (locals := scratch e) _ h.1.1
  · contradiction

theorem checked_source (e : Term Γ t) (observed : Bytes) (h : checkBytes e observed = true)
    {D : Type} {source : D → Val t} {enc : D → Env Γ}
    (corr : Corresponds source enc e) :
    ModuleGrammar (params := Γ.length) (locals := scratch e) (program e) observed ∧
      (∀ d, ∃ r, Wasm1.Runs (program e) (initial e (enc d),.nil) r) ∧
      ∀ d r, Wasm1.Runs (program e) (initial e (enc d),.nil) r →
        Prefix Γ.length (initial e (enc d)) r.1 ∧ wDecode t r.2 = some (source d) := by
  refine ⟨(check_sound e observed h).2.1, fun d => program_defined e (enc d), ?_⟩
  intro d r hr
  refine ⟨(program_all_runs e (enc d) r hr).1,?_⟩
  rw [← corr d]
  exact program_decoded e (enc d) r hr

end ProofScript.Shared.WArtifact
