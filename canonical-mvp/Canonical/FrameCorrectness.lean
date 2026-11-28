import Canonical.FrameProof

namespace Canonical.Frames

def ExecutesValue (x y : Nat) (calls : List (Nat → Nat → Option Nat))
    (visible : Nat) (code : List Instr) (locals stack : List Nat) (value : Nat) : Prop :=
  ∃ after, after.length = locals.length ∧ after.take visible = locals.take visible ∧
    execute x y calls code ⟨locals, stack⟩ = some ⟨after, value :: stack⟩

private theorem initialized_prefix (locals : List Nat) (d value : Nat) (h : d < locals.length) :
    ((locals.set d value).take (d+1)).reverse = value :: (locals.take d).reverse := by
  have hs : d < (locals.set d value).length := by simpa using h
  rw [List.take_succ_eq_append_getElem hs, List.take_set_of_le (Nat.le_refl d)]
  simp [h]

private theorem prefix_take (a b : List Nat) (small large : Nat)
    (h : a.take large = b.take large) (hle : small ≤ large) :
    a.take small = b.take small := by
  have e := congrArg (List.take small) h
  simpa [List.take_take, Nat.min_eq_left hle] using e

private theorem slot_lookup (locals : List Nat) (d index : Nat) (h : d ≤ locals.length)
    (hi : index < d) :
    ((locals.take d).reverse)[index]? = locals[d+1-index-2]? := by
  have hlen : (locals.take d).length = d := by simp [Nat.min_eq_left h]
  have hr := List.getElem?_reverse (l := locals.take d) (i := index) (by omega)
  have hs : d-1-index < d := by omega
  rw [hr, hlen, List.getElem?_take_of_lt hs]
  congr 1
  omega

def frameSyntax : Scope.Term → Prop
  | .x | .y | .word _ | .bool _ | .localRef _ => True
  | .add a b | .mul a b | .eq a b | .lt a b | .bind a b | .call _ a b =>
    frameSyntax a ∧ frameSyntax b
  | .ite c a b | .checkedPair c a b => frameSyntax c ∧ frameSyntax a ∧ frameSyntax b
  | .readPair i a b f => frameSyntax i ∧ frameSyntax a ∧ frameSyntax b ∧ frameSyntax f
  | .boundedLoop n a b => n ≤ 16 ∧ frameSyntax a ∧ frameSyntax b

set_option maxHeartbeats 1500000 in
theorem compile_term_correct (t : Scope.Term) (calls : List (Nat → Nat → Option Nat)) (x y : Nat)
    (d : Nat) (locals stack : List Nat) (v : Nat)
    (syntaxOk : frameSyntax t)
    (hslots : d + slots t ≤ locals.length)
    (hv : Scope.denote calls (locals.take d).reverse x y t = some v) :
    ExecutesValue x y calls d (compileTerm d t) locals stack v := by
  induction t generalizing d locals stack v with
  | x | y | word _ =>
    simp [Scope.denote] at hv
    subst v
    exact ⟨locals, rfl, rfl, by simp [compileTerm, execute]⟩
  | bool b =>
    simp [Scope.denote] at hv
    subst v
    exact ⟨locals, rfl, rfl, by simp [compileTerm, execute, Nat.mod_eq_of_lt (bit_in_range b)]⟩
  | localRef index =>
    have hi : index < d := by
      have hi' : index < ((locals.take d).reverse).length := by
        by_cases hi : index < ((locals.take d).reverse).length
        · exact hi
        · have hn : ((locals.take d).reverse)[index]? = none :=
            List.getElem?_eq_none (by omega)
          simp only [Scope.denote, hn] at hv
          contradiction
      simpa [List.length_take, Nat.min_eq_left (show d ≤ locals.length by omega)] using hi'
    have hget : locals[d+1-index-2]? = some v := by
      simpa [Scope.denote, slot_lookup locals d index (by omega) hi] using hv
    exact ⟨locals, rfl, rfl, by simp [compileTerm, execute, hget]⟩
  | add a b ia ib | mul a b ia ib | eq a b ia ib | lt a b ia ib =>
    have haBound : d + slots a ≤ locals.length := by simp [slots] at hslots; omega
    have hbBound : d + slots b ≤ locals.length := by simp [slots] at hslots; omega
    cases ha : Scope.denote calls (locals.take d).reverse x y a <;>
      cases hb : Scope.denote calls (locals.take d).reverse x y b <;>
      simp [Scope.denote, ha, hb] at hv
    rename_i av bv
    subst v
    obtain ⟨mid, lenA, prefixA, runA⟩ := ia d locals stack av syntaxOk.1 haBound ha
    obtain ⟨final, lenB, prefixB, runB⟩ :=
      ib d mid (av :: stack) bv syntaxOk.2 (by rwa [lenA]) (by simpa [prefixA] using hb)
    refine ⟨final, lenB.trans lenA, prefixB.trans prefixA, ?_⟩
    simp [compileTerm, List.append_assoc, execute_append, runA, runB, execute]
  | call index a b ia ib =>
    have haBound : d + slots a ≤ locals.length := by simp [slots] at hslots; omega
    have hbBound : d + slots b ≤ locals.length := by simp [slots] at hslots; omega
    cases hf : calls[index]? <;> cases ha : Scope.denote calls (locals.take d).reverse x y a <;>
      cases hb : Scope.denote calls (locals.take d).reverse x y b <;>
      simp [Scope.denote, hf, ha, hb] at hv
    rename_i fn av bv
    obtain ⟨mid, lenA, prefixA, runA⟩ := ia d locals stack av syntaxOk.1 haBound ha
    obtain ⟨final, lenB, prefixB, runB⟩ :=
      ib d mid (av :: stack) bv syntaxOk.2 (by rwa [lenA]) (by simpa [prefixA] using hb)
    refine ⟨final, lenB.trans lenA, prefixB.trans prefixA, ?_⟩
    simp [compileTerm, List.append_assoc, execute_append, runA, runB, execute, hf, hv]
  | bind a b ia ib =>
    have haBound : d + slots a ≤ locals.length := by simp [slots] at hslots; omega
    have hbBound : d+1 + slots b ≤ locals.length := by simp [slots] at hslots; omega
    cases ha : Scope.denote calls (locals.take d).reverse x y a with
    | none => simp [Scope.denote, ha] at hv
    | some av =>
      obtain ⟨mid, lenA, prefixA, runA⟩ := ia d locals stack av syntaxOk.1 haBound ha
      have hbLocal := initialized_prefix mid d av (by omega)
      have hb : Scope.denote calls (((mid.set d av).take (d+1)).reverse) x y b = some v := by
        simpa [Scope.denote, ha, hbLocal, prefixA] using hv
      obtain ⟨final, lenB, prefixB, runB⟩ :=
        ib (d+1) (mid.set d av) stack v syntaxOk.2 (by simpa [lenA] using hbBound) hb
      refine ⟨final, by simpa [lenA] using lenB, ?_, ?_⟩
      · rw [prefix_take _ _ d (d+1) prefixB (by omega), List.take_set_of_le (Nat.le_refl d), prefixA]
      · simp [compileTerm, List.append_assoc, execute_append, runA, execute, runB]
  | ite c a b ic ia ib =>
    have hcBound : d + slots c ≤ locals.length := by simp [slots] at hslots; omega
    have haBound : d + slots a ≤ locals.length := by simp [slots] at hslots; omega
    have hbBound : d + slots b ≤ locals.length := by simp [slots] at hslots; omega
    cases hc : Scope.denote calls (locals.take d).reverse x y c with
    | none => simp [Scope.denote, hc] at hv
    | some cv =>
      obtain ⟨mid, lenC, prefixC, runC⟩ := ic d locals stack cv syntaxOk.1 hcBound hc
      by_cases hcv : cv = 0
      · have hb : Scope.denote calls (mid.take d).reverse x y b = some v := by
          simpa [Scope.denote, hc, hcv, prefixC] using hv
        obtain ⟨final, lenB, prefixB, runB⟩ :=
          ib d mid stack v syntaxOk.2.2 (by rwa [lenC]) hb
        exact ⟨final, lenB.trans lenC, prefixB.trans prefixC,
          by simp [compileTerm, execute_append, execute, runC, runB, hcv]⟩
      · have ha : Scope.denote calls (mid.take d).reverse x y a = some v := by
          simpa [Scope.denote, hc, hcv, prefixC] using hv
        obtain ⟨final, lenA, prefixA, runA⟩ :=
          ia d mid stack v syntaxOk.2.1 (by rwa [lenC]) ha
        exact ⟨final, lenA.trans lenC, prefixA.trans prefixC,
          by simp [compileTerm, execute_append, execute, runC, runA, hcv]⟩
  | readPair i a b fallback ii ia ib iff =>
    have hiBound : d + slots i ≤ locals.length := by simp [slots] at hslots; omega
    have haBound : d + slots a ≤ locals.length := by simp [slots] at hslots; omega
    have hbBound : d + slots b ≤ locals.length := by simp [slots] at hslots; omega
    have hfBound : d + slots fallback ≤ locals.length := by simp [slots] at hslots; omega
    cases hi : Scope.denote calls (locals.take d).reverse x y i with
    | none => simp [Scope.denote, hi] at hv
    | some idx =>
      obtain ⟨mid, lenI, prefixI, runI⟩ := ii d locals stack idx syntaxOk.1 hiBound hi
      by_cases h0 : idx = 0
      · have ha : Scope.denote calls (mid.take d).reverse x y a = some v := by
          simpa [Scope.denote, hi, h0, prefixI] using hv
        obtain ⟨final, lenA, prefixA, runA⟩ :=
          ia d mid stack v syntaxOk.2.1 (by rwa [lenI]) ha
        exact ⟨final, lenA.trans lenI, prefixA.trans prefixI,
          by simp [compileTerm, pairCode, execute_append, execute, runI, runA, h0, bit, modulus]⟩
      · obtain ⟨mid2, lenI2, prefixI2, runI2⟩ :=
          ii d mid stack idx syntaxOk.1 (by rwa [lenI]) (by simpa [prefixI] using hi)
        by_cases h1 : idx = 1
        · have hb : Scope.denote calls (mid2.take d).reverse x y b = some v := by
            simpa [Scope.denote, hi, h0, h1, prefixI2, prefixI] using hv
          obtain ⟨final, lenB, prefixB, runB⟩ :=
            ib d mid2 stack v syntaxOk.2.2.1 (by rw [lenI2, lenI]; exact hbBound) hb
          exact ⟨final, lenB.trans (lenI2.trans lenI), prefixB.trans (prefixI2.trans prefixI),
            by simp [compileTerm, pairCode, execute_append, execute, runI, runI2, runB, h0, h1, bit, modulus]⟩
        · have hf : Scope.denote calls (mid2.take d).reverse x y fallback = some v := by
            simpa [Scope.denote, hi, h0, h1, prefixI2, prefixI] using hv
          obtain ⟨final, lenF, prefixF, runF⟩ :=
            iff d mid2 stack v syntaxOk.2.2.2 (by rw [lenI2, lenI]; exact hfBound) hf
          exact ⟨final, lenF.trans (lenI2.trans lenI), prefixF.trans (prefixI2.trans prefixI),
            by simp [compileTerm, pairCode, execute_append, execute, runI, runI2, runF, h0, h1, bit, modulus]⟩
  | checkedPair i a b ii ia ib =>
    have hiBound : d + slots i ≤ locals.length := by simp [slots] at hslots; omega
    have haBound : d + slots a ≤ locals.length := by simp [slots] at hslots; omega
    have hbBound : d + slots b ≤ locals.length := by simp [slots] at hslots; omega
    cases hi : Scope.denote calls (locals.take d).reverse x y i with
    | none => simp [Scope.denote, hi] at hv
    | some idx =>
      obtain ⟨mid, lenI, prefixI, runI⟩ := ii d locals stack idx syntaxOk.1 hiBound hi
      by_cases h0 : idx = 0
      · have ha : Scope.denote calls (mid.take d).reverse x y a = some v := by
          simpa [Scope.denote, hi, h0, prefixI] using hv
        obtain ⟨final, lenA, prefixA, runA⟩ :=
          ia d mid stack v syntaxOk.2.1 (by rwa [lenI]) ha
        exact ⟨final, lenA.trans lenI, prefixA.trans prefixI,
          by simp [compileTerm, pairCode, execute_append, execute, runI, runA, h0, bit, modulus]⟩
      · obtain ⟨mid2, lenI2, prefixI2, runI2⟩ :=
          ii d mid stack idx syntaxOk.1 (by rwa [lenI]) (by simpa [prefixI] using hi)
        by_cases h1 : idx = 1
        · have hb : Scope.denote calls (mid2.take d).reverse x y b = some v := by
            simpa [Scope.denote, hi, h0, h1, prefixI2, prefixI] using hv
          obtain ⟨final, lenB, prefixB, runB⟩ :=
            ib d mid2 stack v syntaxOk.2.2 (by rw [lenI2, lenI]; exact hbBound) hb
          exact ⟨final, lenB.trans (lenI2.trans lenI), prefixB.trans (prefixI2.trans prefixI),
            by simp [compileTerm, pairCode, execute_append, execute, runI, runI2, runB, h0, h1, bit, modulus]⟩
        · simp [Scope.denote, hi, h0, h1] at hv
  | boundedLoop count initial body ii ib =>
    have hl : d + 2 + slots body ≤ locals.length := by simp [slots] at hslots; omega
    have ha : d + slots initial ≤ locals.length := by simp [slots] at hslots; omega
    cases hx : Scope.denote calls (locals.take d).reverse x y initial with
    | none => simp [Scope.denote, hx] at hv
    | some initialValue =>
      obtain ⟨mid, lenI, prefixI, runI⟩ :=
        ii d locals stack initialValue syntaxOk.2.1 ha hx
      let start := mid.set (d+1) initialValue
      have startLen : start.length = locals.length := by simp [start, lenI]
      have startPrefix : start.take d = locals.take d := by
        rw [show start = mid.set (d+1) initialValue from rfl, List.take_set_of_le (by omega), prefixI]
      have startAcc : start[d+1]? = some initialValue := by
        simp [start, List.getElem?_set_self (show d+1 < mid.length by omega)]
      let step := fun n value =>
        Scope.denote calls (value :: n % modulus :: (locals.take d).reverse) x y body
      have hs : Scope.runSteps step count initialValue = some v := by
        simpa [Scope.denote, hx, step] using hv
      have stepRuns (n value : Nat) (h : Scope.runSteps step n initialValue = some value) :
          ∃ post, post.length = locals.length ∧ post.take d = locals.take d ∧
            post[d+1]? = some value ∧
            execute x y calls (loopCode d n (compileTerm (d+2) body)) ⟨start, stack⟩ =
              some ⟨post, stack⟩ := by
        induction n generalizing value with
        | zero =>
          have he : initialValue = value := by simpa [Scope.runSteps] using h
          subst value
          exact ⟨start, startLen, startPrefix, startAcc, by simp [loopCode, execute]⟩
        | succ n ih =>
          cases hm : Scope.runSteps step n initialValue with
          | none => simp [Scope.runSteps, hm] at h
          | some acc =>
            obtain ⟨prev, lenP, preP, accP, runP⟩ := ih acc hm
            let current := prev.set d (n % modulus)
            have lenC : current.length = locals.length := by simp [current, lenP]
            have hidx : d+1 < current.length := by omega
            have accC : current[d+1]? = some acc := by
              simpa [current, List.getElem?_set_ne (show d ≠ d+1 by omega)] using accP
            have accC' : current[d+1]'hidx = acc := by
              rw [List.getElem?_eq_getElem hidx] at accC
              exact Option.some.inj accC
            have frameEq : (current.take (d+2)).reverse =
                acc :: n % modulus :: (locals.take d).reverse := by
              rw [show d+2 = (d+1)+1 from rfl, List.take_succ_eq_append_getElem hidx,
                accC', List.reverse_append]
              have before := initialized_prefix prev d (n % modulus) (by omega)
              simp [current] at before
              simp [show current.take (d+1) = (prev.set d (n % modulus)).take (d+1) from rfl,
                before, preP]
            have hbody : Scope.denote calls (current.take (d+2)).reverse x y body = some value := by
              simpa [Scope.runSteps, hm, step, frameEq] using h
            obtain ⟨next, lenN, preN, runN⟩ :=
              ib (d+2) current stack value syntaxOk.2.2 (by rwa [lenC]) hbody
            have lenAfter : (next.set (d+1) value).length = locals.length := by simp [lenN, lenC]
            have preserved : (next.set (d+1) value).take d = locals.take d := by
              rw [List.take_set_of_le (by omega), prefix_take _ _ d (d+2) preN (by omega)]
              simp [current, List.take_set_of_le (Nat.le_refl d), preP]
            have newAcc : (next.set (d+1) value)[d+1]? = some value :=
              List.getElem?_set_self (by omega)
            refine ⟨next.set (d+1) value, lenAfter, preserved, newAcc, ?_⟩
            have loopSplit : loopCode d (n+1) (compileTerm (d+2) body) =
                loopCode d n (compileTerm (d+2) body) ++ iterationCode d n (compileTerm (d+2) body) := by
              simp [loopCode, List.range_succ, List.flatMap_append]
            rw [loopSplit, execute_append, runP]
            dsimp [current] at runN
            simp [iterationCode, execute, List.append_assoc, execute_append, runN]
      obtain ⟨final, lenF, prefixF, accF, runF⟩ := stepRuns count v hs
      refine ⟨final, lenF, prefixF, ?_⟩
      dsimp [start] at runF
      simp [compileTerm, Nat.min_eq_left syntaxOk.1, List.append_assoc, execute_append,
        execute, runI, runF, accF]

theorem checked_pair_traps (index first second : Scope.Term)
    (calls : List (Nat → Nat → Option Nat)) (x y d : Nat) (locals stack : List Nat)
    (i : Nat) (hi : Scope.denote calls (locals.take d).reverse x y index = some i)
    (bounds : 2 ≤ i) (syntaxOk : frameSyntax index) (hslots : d + slots index ≤ locals.length) :
    execute x y calls (compileTerm d (.checkedPair index first second)) ⟨locals, stack⟩ = none := by
  obtain ⟨mid, lenI, prefixI, runI⟩ :=
    compile_term_correct index calls x y d locals stack i syntaxOk hslots hi
  obtain ⟨_, _, _, runAgain⟩ :=
    compile_term_correct index calls x y d mid stack i syntaxOk (by rwa [lenI])
      (by simpa [prefixI] using hi)
  have zero : i ≠ 0 := by omega
  have one : i ≠ 1 := by omega
  simp [compileTerm, pairCode, execute_append, execute, runI, runAgain, zero, one, bit, modulus]

theorem invoke_of_lower (t : Scope.Term) (fs : List Scope.Function) (e : Expr) (x y : Nat)
    (hs : frameSyntax t) (h : Scope.lower fs [] t = some e) :
    invoke (lowerFunction t) (Scope.functionModels fs) x y = some (eval x y e) := by
  let locals := List.replicate (slots t) 0
  have hv : Scope.denote (Scope.functionModels fs) (locals.take 0).reverse x y t = some (eval x y e) := by
    simpa using Scope.lower_correct t fs [] x y e h
  obtain ⟨_, _, _, run⟩ :=
    compile_term_correct t (Scope.functionModels fs) x y 0 locals [] (eval x y e) hs
      (by simp [locals]) hv
  dsimp [locals] at run
  simp [invoke, lowerFunction, run]

theorem helper_table_correct (terms : List Scope.Term) (initial result : List Scope.Function)
    (hs : ∀ term ∈ terms, frameSyntax term)
    (h : Scope.lowerHelpers initial terms = some result) :
    callTable (Scope.functionModels initial) (terms.map lowerFunction) = Scope.functionModels result := by
  induction terms generalizing initial with
  | nil =>
    simpa [Scope.lowerHelpers, callTable] using congrArg (Option.map Scope.functionModels) h
  | cons term rest ih =>
    cases ht : Scope.lower initial [] term with
    | none => simp [Scope.lowerHelpers, ht] at h
    | some expr =>
      cases he : infer expr with
      | none => simp [Scope.lowerHelpers, Scope.checkFunction, ht, he] at h
      | some ty =>
        have tail : Scope.lowerHelpers (initial ++ [⟨expr, ty⟩]) rest = some result := by
          simpa [Scope.lowerHelpers, Scope.checkFunction, ht, he] using h
        have agreement :
            invoke (lowerFunction term) (Scope.functionModels initial) =
              (fun x y => some (eval x y expr)) := by
          funext x y
          exact invoke_of_lower term initial expr x y (hs term (by simp)) ht
        have fmap : Scope.functionModels (initial ++ [⟨expr, ty⟩]) =
            Scope.functionModels initial ++ [fun x y => some (eval x y expr)] := by
          simp [Scope.functionModels, List.map_append]
        simp only [List.map_cons, callTable, agreement, ← fmap]
        exact ih (initial ++ [⟨expr, ty⟩]) (fun t hm => hs t (by simp [hm])) tail

theorem call_table_entry (fns : List FunctionBody) (entry : FunctionBody)
    (calls : List (Nat → Nat → Option Nat)) :
    (callTable calls (fns ++ [entry])).getLast? = some (invoke entry (callTable calls fns)) := by
  induction fns generalizing calls with
  | nil => simp [callTable]
  | cons fn fns ih => simp [callTable, ih]

theorem program_correct (p : Scope.Program) (e : Expr) (x y : Nat)
    (helpers : ∀ t ∈ p.helpers, frameSyntax t) (entry : frameSyntax p.entry)
    (h : Scope.lowerProgram p = some e) :
    runModule ((p.helpers ++ [p.entry]).map lowerFunction) x y =
      Scope.denoteProgram p x y := by
  cases fs : Scope.lowerHelpers [] p.helpers with
  | none => simp [Scope.lowerProgram, fs] at h
  | some table =>
    have body : Scope.lower table [] p.entry = some e := by simpa [Scope.lowerProgram, fs] using h
    have ht := helper_table_correct p.helpers [] table helpers fs
    change callTable [] (p.helpers.map lowerFunction) = Scope.functionModels table at ht
    rw [Scope.lower_program_correct p x y e h]
    simp [runModule, List.map_append, call_table_entry, ht, invoke_of_lower _ _ _ _ _ entry body]

theorem framed_bytes_preserve (p : Scope.Program) (e : Expr) (x y : Nat)
    (helpers : ∀ t ∈ p.helpers, frameSyntax t) (entry : frameSyntax p.entry)
    (h : Scope.lowerProgram p = some e)
    (hh : p.helpers.length ≤ 32)
    (hv : BodiesValid 0 ((p.helpers ++ [p.entry]).map lowerFunction))
    (hb : (bodiesPayload ((p.helpers ++ [p.entry]).map lowerFunction)).length < modulus) :
    (do
      let fns := (p.helpers ++ [p.entry]).map lowerFunction
      let bytes := bytesOf (encodeModule fns (fns.length-1) true)
      let decoded ← decode (bytes.data.toList.map UInt8.toNat)
      runModule decoded x y) = Scope.denoteProgram p x y := by
  let fns := (p.helpers ++ [p.entry]).map lowerFunction
  change (do
    let decoded ← decode ((bytesOf (encodeModule fns (fns.length-1) true)).data.toList.map UInt8.toNat)
    runModule decoded x y) = _
  have hn : 0 < fns.length := by simp [fns]
  have hf : fns.length ≤ 33 := by simp [fns]; omega
  rw [decoded_module_bytes fns hn hf hv hb]
  exact program_correct p e x y helpers entry h

end Canonical.Frames
