import Canonical.Binary
import Canonical.Scope

namespace Canonical

private theorem read_uleb_small (n shift fuel : Nat) (rest : List Nat) (h : n < 128) :
    readULEB (fuel+1) shift (uleb (fuel+1) n ++ rest) = some (n * 2^shift, rest) := by
  have hb : ¬ n ≥ 256 := by omega
  simp [uleb, readULEB, h, hb, Nat.mod_eq_of_lt h]

theorem read_uleb_roundtrip (fuel n shift : Nat) (rest : List Nat)
    (h : n < 128^(fuel+1)) :
    readULEB (fuel+1) shift (uleb (fuel+1) n ++ rest) = some (n * 2^shift, rest) := by
  induction fuel generalizing n shift with
  | zero => exact read_uleb_small n shift 0 rest (by simpa using h)
  | succ f ih =>
    by_cases hn : n < 128
    · exact read_uleb_small n shift (f+1) rest hn
    · have hq : n / 128 < 128^(f+1) := by
        apply (Nat.div_lt_iff_lt_mul (by decide : 0 < 128)).2
        rw [← Nat.pow_succ]
        exact h
      let b := n % 128 + 128
      have hb256 : ¬ b ≥ 256 := by dsimp [b]; omega
      have hb128 : ¬ b < 128 := by dsimp [b]; omega
      have hm : b % 128 = n % 128 := by dsimp [b]; omega
      have hstep := ih (n/128) (shift+7) hq
      rw [uleb, if_neg hn]
      change readULEB (f+1+1) shift (b :: (uleb (f+1) (n/128) ++ rest)) = _
      simp only [readULEB, if_neg hb256, if_neg hb128, hm, hstep, Option.bind_some]
      have hnum : (n % 128) * 2^shift + (n/128) * 2^(shift+7) = n * 2^shift := by
        calc
          _ = (n % 128 + 128 * (n/128)) * 2^shift := by
            rw [Nat.pow_add, show (2:Nat)^7 = 128 by decide, Nat.add_mul]
            ac_rfl
          _ = _ := congrArg (· * 2^shift) (Nat.mod_add_div n 128)
      simp [hnum]

theorem read_unsigned_roundtrip (n : Nat) (rest : List Nat) (h : n < modulus) :
    readULEB 5 0 (unsigned n ++ rest) = some (n, rest) := by
  simpa [unsigned] using read_uleb_roundtrip 4 n 0 rest (by unfold modulus at h; omega)

theorem read_length_roundtrip (n : Nat) (rest : List Nat) (h : n < modulus) :
    readCanonicalLength (unsigned n ++ rest) = some (n, rest) := by
  simp [readCanonicalLength, read_unsigned_roundtrip n rest h, h]

def functionBody (e : Expr) : List Nat :=
  0 :: encodeCode (compile e) ++ [11]

def codePayload (e : Expr) : List Nat :=
  1 :: unsigned (functionBody e).length ++ functionBody e

theorem module_parts (e : Expr) :
    wasm e = modulePrefix ++ (unsigned (codePayload e).length ++ codePayload e) := by
  simp [wasm, encodeModule, wasmMagic, wasmScalarType, encodeSized, encodeBody,
    modulePrefix, wasmSection, codePayload, functionBody, unsigned, uleb, List.append_assoc]

theorem decode_framed_module_roundtrip (e : Expr) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    decodeFramedModule (wasm e) = some (compile e) := by
  rw [module_parts, decodeFramedModule]
  simp only [List.take_left, List.drop_left, bne_self_eq_false, Bool.false_eq_true, ↓reduceIte]
  rw [read_length_roundtrip _ _ hp]
  simp only [bind, Option.bind, bne_self_eq_false, Bool.false_eq_true, ↓reduceIte]
  change (do
    let (sz, body) ← readCanonicalLength (unsigned (functionBody e).length ++ functionBody e)
    if sz != body.length then none else
      match body with
      | 0 :: is => decodeUntilEnd is
      | _ => none) = _
  rw [read_length_roundtrip _ _ hb]
  simpa [functionBody] using decode_stream_roundtrip (compile e) (compiled_valid e he)

theorem decode_module_roundtrip (e : Expr) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    decodeModule (wasm e) = some (compile e) := by
  have hs : stackEffect (compile e) 0 = some 1 := by
    simpa [stackEffect, stackEffectWith] using compiled_stack_effect_with 0 0 false e [] 0
  simp [decodeModule, decode_framed_module_roundtrip e he hb hp, hs]

theorem framed_compilation_correct (e : Expr) (x y : Nat) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    (do let is ← decodeModule (wasm e); run x y is []) = some [eval x y e] := by
  simp [decode_module_roundtrip e he hb hp, compile_closed]

def ByteList (bs : List Nat) : Prop := ∀ b ∈ bs, b < 256

theorem bytes_append (a b : List Nat) : ByteList (a ++ b) ↔ ByteList a ∧ ByteList b := by
  simp [ByteList, List.mem_append, or_imp, forall_and]

theorem bytes_cons (a : Nat) (bs : List Nat) : ByteList (a :: bs) ↔ a < 256 ∧ ByteList bs := by
  simp [ByteList, List.mem_cons, or_imp, forall_and]

theorem bytes_nil : ByteList [] := by simp [ByteList]

theorem unsigned_bytes (fuel n : Nat) : ByteList (uleb fuel n) := by
  induction fuel generalizing n with
  | zero => simp [uleb, ByteList]
  | succ f ih =>
    by_cases h : n < 128
    · simp [uleb, h, bytes_cons, ByteList]
      omega
    · have hb : n % 128 + 128 < 256 := by omega
      simp [uleb, h, bytes_cons, hb, ih]

theorem padded_bytes (n : Nat) : ByteList (sleb32 n) := by
  have hh : (n % modulus / 268435456) % 16 < 16 := by omega
  have hb : (if 8 ≤ (n % modulus / 268435456) % 16
      then (n % modulus / 268435456) % 16 + 112
      else (n % modulus / 268435456) % 16) < 256 := by split <;> omega
  simp only [sleb32, bytes_cons, bytes_nil, and_true]
  exact ⟨by omega, by omega, by omega, by omega, hb⟩

mutual
theorem instruction_bytes (i : Instr) (h : instrValid i) : ByteList (encodeInstr i) := by
  cases i with
  | x | y | add | mul | eq | lt | trap => simp [encodeInstr, bytes_cons, bytes_nil]
  | lit n => simp [encodeInstr, bytes_cons, padded_bytes]
  | localGet index | localSet index =>
    have hi : 2 ≤ index ∧ index < 128 := by simpa [instrValid] using h
    have hb : index < 256 := by omega
    simp [encodeInstr, bytes_cons, bytes_nil, hb]
  | call index =>
    have hi : index < 128 := by simpa [instrValid] using h
    have hb : index < 256 := by omega
    simp [encodeInstr, bytes_cons, bytes_nil, hb]
  | branch yes no =>
    have arms : codeValid yes ∧ codeValid no := by simpa [instrValid] using h
    have hy := instruction_list_bytes yes arms.1
    have hn := instruction_list_bytes no arms.2
    simp [encodeInstr, bytes_append, bytes_cons, bytes_nil, hy, hn]
  | memoryCell second body =>
    have hb : codeValid body := by simpa [instrValid] using h
    have bodyBytes := instruction_list_bytes body hb
    cases second <;> simp [encodeInstr, cellHeader, memoryCellTail, cellImmediate, bytes_append,
      bytes_cons, bytes_nil, bodyBytes]
termination_by sizeOf i
decreasing_by all_goals (subst_vars; simp_wf <;> omega)

theorem instruction_list_bytes (code : List Instr) (h : codeValid code) : ByteList (encodeCode code) := by
  cases code with
  | nil => simp [encodeCode, ByteList]
  | cons i is =>
    rw [encodeCode_cons]
    have both : instrValid i ∧ codeValid is := by simpa [codeValid] using h
    exact (bytes_append _ _).2 ⟨instruction_bytes i both.1, instruction_list_bytes is both.2⟩
termination_by sizeOf code
decreasing_by all_goals (subst_vars; simp_wf <;> omega)
end

theorem module_bytes (e : Expr) (h : validLiterals e) : ByteList (wasm e) := by
  have headerBytes : ByteList modulePrefix := by
    simp [modulePrefix, wasmSection, unsigned, uleb, bytes_append, bytes_cons, bytes_nil]
  rw [module_parts]
  simp only [codePayload, functionBody, bytes_append, bytes_cons, unsigned, unsigned_bytes,
    headerBytes, instruction_list_bytes _ (compiled_valid e h), bytes_nil]
  decide

theorem wasmBytes_toNat (e : Expr) (h : validLiterals e) :
    (wasmBytes e).data.toList.map UInt8.toNat = wasm e := by
  simp only [wasmBytes, bytesOf, List.toList_toArray, List.map_map]
  calc
    _ = (wasm e).map id := by
      apply List.map_congr_left
      intro b hb
      exact UInt8.toNat_ofNat_of_lt' (module_bytes e h b hb)
    _ = _ := List.map_id _

theorem decoded_bytes_roundtrip (e : Expr) (he : validLiterals e)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    decodeModule ((wasmBytes e).data.toList.map UInt8.toNat) = some (compile e) := by
  rw [wasmBytes_toNat e he, decode_module_roundtrip e he hb hp]

theorem normalized_bytes_correct (p : Scope.Program) (e : Expr) (x y : Nat)
    (hlower : Scope.lowerProgram p = some e) (htype : ∃ ty, infer e = some ty)
    (hb : (functionBody e).length < modulus) (hp : (codePayload e).length < modulus) :
    (do let code ← decodeModule ((wasmBytes e).data.toList.map UInt8.toNat); run x y code []) =
      (Scope.denoteProgram p x y).map (fun value => [value]) := by
  obtain ⟨ty, ht⟩ := htype
  rw [decoded_bytes_roundtrip e (inferred_literals_valid e ty ht) hb hp]
  exact Scope.lowered_program_executes p x y e hlower

end Canonical
