import Canonical.Scope
import Canonical.SourceProof

namespace Canonical.Scope

theorem numeral_roundtrip (n : Nat) (stop : Char) (rest : List Char)
    (hs : stop.isDigit = false) :
    numeral ((toString n).data ++ stop :: rest) = some (n, stop :: rest) := by
  obtain ⟨takeDigits, dropDigits, parseDigits⟩ := repr_scans n stop rest hs
  simp only [String.toList] at takeDigits dropDigits parseDigits
  simp [numeral, takeDigits, dropDigits, parseDigits]

set_option maxHeartbeats 1000000 in
theorem body_roundtrip (e : Term) (fuel : Nat) (rest : List Char)
    (hf : depth e ≤ fuel) :
    parseBody fuel ((render e).data ++ rest) = some (e, rest) := by
  induction e generalizing fuel rest with
  | x | y =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f => rfl
  | bool b =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f => cases b <;> rfl
  | word n | localRef n =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have hn := numeral_roundtrip n ')' rest rfl
      simp [render, String.toList, List.append_assoc, parseBody, parseBodyStep,
        parseAtom, take, consume, hn]
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib | bind a b ia ib =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have ha : depth a ≤ f := by simp [depth] at hf; omega
      have hb : depth b ≤ f := by simp [depth] at hf; omega
      simp [render, String.toList, List.append_assoc, parseBody, parseBodyStep,
        parseAtom, take, consume, ia f _ ha, ib f _ hb]
  | call n a b ia ib | boundedLoop n a b ia ib =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have ha : depth a ≤ f := by simp [depth] at hf; omega
      have hb : depth b ≤ f := by simp [depth] at hf; omega
      have hn := numeral_roundtrip n ',' ((render a).data ++ ',' :: ((render b).data ++ ')' :: rest)) rfl
      simp [render, String.toList, List.append_assoc, parseBody, parseBodyStep,
        parseAtom, take, consume, hn, ia f _ ha, ib f _ hb]
  | ite c a b ic ia ib | checkedPair c a b ic ia ib =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have hc : depth c ≤ f := by simp [depth] at hf; omega
      have ha : depth a ≤ f := by simp [depth] at hf; omega
      have hb : depth b ≤ f := by simp [depth] at hf; omega
      simp [render, String.toList, List.append_assoc, parseBody, parseBodyStep,
        parseAtom, take, consume, ic f _ hc, ia f _ ha, ib f _ hb]
  | readPair i a b d ii ia ib id =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have hi : depth i ≤ f := by simp [depth] at hf; omega
      have ha : depth a ≤ f := by simp [depth] at hf; omega
      have hb : depth b ≤ f := by simp [depth] at hf; omega
      have hd : depth d ≤ f := by simp [depth] at hf; omega
      simp [render, String.toList, List.append_assoc, parseBody, parseBodyStep,
        parseAtom, take, consume, ii f _ hi, ia f _ ha, ib f _ hb, id f _ hd]

theorem definition_roundtrip (name : String) (e : Term) (rest : List Char)
    (hf : depth e ≤ 128) :
    parseDefinition name ((emitDefinition name e).data ++ rest) = some (e, rest) := by
  have hb := body_roundtrip e 128 ('\n' :: rest) hf
  have pre := consume_prefix (signature name).data ((render e).data ++ '\n' :: rest)
  simp [parseDefinition, emitDefinition, List.append_assoc, take, String.toList, pre, hb, consume]

private theorem calc_helper_disjoint (index : Nat) (e : Term) (rest : List Char) :
    take (signature "calc") ((emitDefinition ("f" ++ toString index) e).data ++ rest) = none := by
  rfl

theorem definitions_roundtrip (terms : List Term) (entry : Term)
    (index fuel : Nat) (hf : terms.length ≤ fuel)
    (he : depth entry ≤ 128)
    (ht : ∀ term ∈ terms, depth term ≤ 128) :
    parseDefinitions index fuel (emitDefinitions index entry terms).data =
      some ⟨terms, entry⟩ := by
  induction terms generalizing index fuel with
  | nil =>
    have hd := definition_roundtrip "calc" entry [] he
    simp only [List.append_nil] at hd
    cases fuel <;> simp [parseDefinitions, emitDefinitions, hd]
  | cons term rest ih =>
    cases fuel with
    | zero => simp at hf
    | succ fuel =>
      have hf' : rest.length ≤ fuel := by simpa using hf
      have hd := definition_roundtrip ("f" ++ toString index) term
        (emitDefinitions (index+1) entry rest).data (ht term (by simp))
      have hr := ih (index+1) fuel hf' (fun t hm => ht t (by simp [hm]))
      have hcalc :
          parseDefinition "calc" ((emitDefinition ("f" ++ toString index) term).data ++
            (emitDefinitions (index+1) entry rest).data) = none := by
        simp [parseDefinition, calc_helper_disjoint]
      simp [parseDefinitions, emitDefinitions, hcalc, hd, hr]

theorem program_roundtrip (p : Program)
    (hs : (emitProgram p).length ≤ 16384)
    (hn : p.helpers.length ≤ 32)
    (he : depth p.entry ≤ 128)
    (ht : ∀ term ∈ p.helpers, depth term ≤ 128) :
    parseProgram (emitProgram p) = some p := by
  cases p with
  | mk terms entry =>
    have hd := definitions_roundtrip terms entry 0 32 hn he ht
    change (emitDefinitions 0 entry terms).length ≤ 16384 at hs
    simp [parseProgram, emitProgram, Nat.not_lt.mpr hs, hd, String.toList]

theorem parsed_program_binds_text (s : String) (p : Program)
    (h : parseProgram s = some p) : emitProgram p = s := by
  unfold parseProgram at h
  split at h
  · contradiction
  · cases hd : parseDefinitions 0 32 s.data with
    | none => simp [hd] at h
    | some q =>
      by_cases hq : emitProgram q = s
      · have he : q = p := by simpa [hd, hq] using h
        exact he ▸ hq
      · simp [hd, hq] at h

end Canonical.Scope
