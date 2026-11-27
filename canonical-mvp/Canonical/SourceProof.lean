import Canonical

namespace Canonical

private theorem digit_properties (n : Nat) (h : n < 10) :
    (Nat.digitChar n).isDigit = true ∧ (Nat.digitChar n).toNat - '0'.toNat = n := by
  have casesN : n = 0 ∨ n = 1 ∨ n = 2 ∨ n = 3 ∨ n = 4 ∨ n = 5 ∨
      n = 6 ∨ n = 7 ∨ n = 8 ∨ n = 9 := by omega
  rcases casesN with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide

private theorem digits_suffix (fuel n : Nat) (suffix : List Char) :
    Nat.toDigitsCore 10 fuel n suffix = Nat.toDigitsCore 10 fuel n [] ++ suffix := by
  induction fuel generalizing n suffix with
  | zero => rfl
  | succ fuel ih =>
    simp only [Nat.toDigitsCore]
    split
    · rfl
    · rw [ih (n/10) (Nat.digitChar (n%10) :: suffix), ih (n/10) [Nat.digitChar (n%10)]]
      simp only [List.append_assoc, List.singleton_append]

private theorem digits_properties (fuel n : Nat) (h : n ≤ fuel) :
    let cs := Nat.toDigitsCore 10 (fuel+1) n []
    cs.all Char.isDigit = true ∧ cs ≠ [] ∧ cs.foldl decimalStep 0 = n := by
  induction fuel generalizing n with
  | zero =>
    have hn : n = 0 := by omega
    subst n
    decide
  | succ fuel ih =>
    rw [Nat.toDigitsCore.eq_2]
    let digit := Nat.digitChar (n % 10)
    have ⟨hd, hv⟩ := digit_properties (n % 10) (by omega)
    by_cases hn : n/10 = 0
    · have hr : n % 10 = n := by omega
      rw [if_pos hn]
      refine ⟨by simpa using hd, by simp, ?_⟩
      change decimalStep 0 (Nat.digitChar (n % 10)) = n
      unfold decimalStep
      rw [Nat.zero_mul, Nat.zero_add, hv, hr]
    · have hn' : n/10 ≤ fuel := by omega
      have hr := Nat.mod_add_div n 10
      have ⟨hall, hne, hfold⟩ := ih (n/10) hn'
      rw [if_neg hn, digits_suffix]
      refine ⟨by simp [hall, hd], by simp, ?_⟩
      rw [List.foldl_append, hfold]
      change decimalStep (n / 10) (Nat.digitChar (n % 10)) = n
      rw [decimalStep, hv]
      omega

theorem repr_scans (n : Nat) (stop : Char) (rest : List Char) (hs : stop.isDigit = false) :
    ((toString n).toList ++ stop :: rest).takeWhile Char.isDigit = (toString n).toList ∧
    ((toString n).toList ++ stop :: rest).dropWhile Char.isDigit = stop :: rest ∧
    parseDecimal (toString n).toList = some n := by
  have ⟨hall, hne, hfold⟩ := digits_properties n n (Nat.le_refl n)
  change (Nat.toDigits 10 n).all Char.isDigit = true at hall
  change Nat.toDigits 10 n ≠ [] at hne
  change (Nat.toDigits 10 n).foldl decimalStep 0 = n at hfold
  have scan (cs : List Char) (h : cs.all Char.isDigit = true) :
      (cs ++ stop :: rest).takeWhile Char.isDigit = cs ∧
      (cs ++ stop :: rest).dropWhile Char.isDigit = stop :: rest := by
    induction cs with
    | nil => simp [List.takeWhile, List.dropWhile, hs]
    | cons c cs ih =>
      simp only [List.all_cons, Bool.and_eq_true] at h
      simp [List.takeWhile, List.dropWhile, h.1, (ih h.2).1, (ih h.2).2]
  refine ⟨(scan _ hall).1, (scan _ hall).2, ?_⟩
  change parseDecimal (Nat.toDigits 10 n) = some n
  simp [parseDecimal, hne, hall, hfold]

theorem consume_prefix (ps rest : List Char) :
    consume ps (ps ++ rest) = some rest := by
  induction ps with
  | nil => rfl
  | cons c ps ih => simp [consume, ih]

set_option maxHeartbeats 2000000 in
theorem body_roundtrip (t : Target) (e : Expr) (fuel : Nat) (rest : List Char)
    (hf : depth e ≤ fuel) (hl : validLiterals e) :
    parseBody t fuel ((render t e).toList ++ rest) = some (e, rest) := by
  induction e generalizing fuel rest with
  | x | y =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f => cases t <;> rfl
  | bool b =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f => cases b <;> cases t <;> rfl
  | lit n =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have ⟨take, drop, parse⟩ := repr_scans n ')' rest rfl
      simp only [String.toList] at take drop parse
      have hr : ¬ n ≥ modulus := Nat.not_le.mpr hl
      cases t <;> simp [render, String.toList, String.data_append, List.append_assoc, parseBody, parseBodyStep,
        conditionalSyntax, consume, take, drop, parse, hr]
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have ha : depth a ≤ f := by simp [depth] at hf; omega
      have hb : depth b ≤ f := by simp [depth] at hf; omega
      simp only [String.toList] at ia ib
      cases t <;> simp [render, String.toList, String.data_append, List.append_assoc, parseBody, parseBodyStep,
        conditionalSyntax, consume, ia f _ ha hl.1, ib f _ hb hl.2]
  | ite c a b ic ia ib =>
    cases fuel with
    | zero => simp [depth] at hf
    | succ f =>
      have hc : depth c ≤ f := by simp [depth] at hf; omega
      have ha : depth a ≤ f := by simp [depth] at hf; omega
      have hb : depth b ≤ f := by simp [depth] at hf; omega
      simp only [String.toList] at ic ia ib
      cases t <;> simp [render, renderConditional, String.toList, String.data_append, List.append_assoc, parseBody, parseBodyStep,
        conditionalSyntax, consume, ic f _ hc hl.1, ia f _ ha hl.2.1, ib f _ hb hl.2.2]

private theorem consume_header (t : Target) (comparisons : Bool) (body : List Char) :
    let input := (targetHeader t comparisons).toList ++ body
    (consume (targetHeader t true).toList input <|>
      consume (targetHeader t false).toList input) = some body := by
  cases comparisons
  · dsimp
    rw [consume_prefix]
    cases t
    case ps =>
      have he : targetHeader .ps true = targetHeader .ps false := rfl
      rw [he, consume_prefix]
      rfl
    all_goals rfl
  · simp [consume_prefix]

theorem source_text_roundtrip (t : Target) (e : Expr) (ty : Ty)
    (ht : infer e = some ty) (hf : depth e ≤ 128) (hs : (emit t e).length ≤ 16384) :
    reconstruct t (emit t e) = some e := by
  have hl := inferred_literals_valid e ty ht
  have hb := body_roundtrip t e 128 (footer t).toList hf hl
  have hp : parseCandidate t (emit t e) = some e := by
    unfold parseCandidate
    rw [if_neg (Nat.not_lt.mpr hs)]
    have splitHeader :
        (emit t e).toList = (targetHeader t (usesComparisons e)).toList ++
          ((render t e).toList ++ (footer t).toList) := by
      simp [emit, String.toList, List.append_assoc]
    have header := consume_header t (usesComparisons e) ((render t e).toList ++ (footer t).toList)
    dsimp only at header
    simp only [String.toList] at splitHeader header hb
    simp [String.toList, splitHeader, header, hb]
  simp [reconstruct, hp, ht]

end Canonical
