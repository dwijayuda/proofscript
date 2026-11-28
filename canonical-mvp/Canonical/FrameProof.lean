import Canonical.Frames

namespace Canonical.Frames

theorem read_sized_roundtrip (body rest : List Nat) (h : body.length < modulus) :
    readSized (encodeSized body ++ rest) = some (body, rest) := by
  simp [readSized, encodeSized, List.append_assoc, read_length_roundtrip _ _ h, List.take_left,
    List.drop_left]

theorem read_section_roundtrip (id : Nat) (body rest : List Nat) (h : body.length < modulus) :
    readSection id (wasmSection id body ++ rest) = some (body, rest) := by
  change readSection id (id :: (encodeSized body ++ rest)) = _
  simp [readSection, read_sized_roundtrip _ _ h]

theorem parse_body_roundtrip (position : Nat) (fn : FunctionBody)
    (hl : fn.locals ≤ 126) (hc : codeValid fn.code)
    (hs : stackEffectWith fn.locals position true fn.code 0 = some 1) :
    parseBody position (encodeBody fn) = some fn := by
  cases fn with
  | mk locals code =>
    change locals ≤ 126 at hl
    change codeValid code at hc
    change stackEffectWith locals position true code 0 = some 1 at hs
    have he := decode_stream_roundtrip code hc
    by_cases hz : locals = 0
    · subst locals
      simp [parseBody, encodeBody, parseLocals, he, hs]
    · have h₁ : 1 ≤ locals := by omega
      have h₂ : locals < modulus := by unfold modulus; omega
      have read := read_length_roundtrip locals (127 :: (encodeCode code ++ [11])) h₂
      simp [parseBody, encodeBody, parseLocals, List.append_assoc, hz, read, he, hs, h₁, hl]

def BodiesValid (position : Nat) : List FunctionBody → Prop
  | [] => True
  | fn :: rest =>
    fn.locals ≤ 126 ∧ codeValid fn.code ∧
    stackEffectWith fn.locals position true fn.code 0 = some 1 ∧
    (encodeBody fn).length < modulus ∧ BodiesValid (position+1) rest

theorem read_bodies_roundtrip (fns : List FunctionBody) (position : Nat) (tail : List Nat)
    (h : BodiesValid position fns) :
    readBodies position fns.length (fns.flatMap (encodeSized ∘ encodeBody) ++ tail) =
      some (fns, tail) := by
  induction fns generalizing position with
  | nil => rfl
  | cons fn rest ih =>
    have ⟨hl, hc, hs, hn, hr⟩ := h
    have next := ih (position+1) hr
    simp only [List.flatMap] at next
    simp [readBodies, List.flatMap, List.append_assoc, read_sized_roundtrip _ _ hn,
      parse_body_roundtrip _ _ hl hc hs, next]

def typePayload (fns : List FunctionBody) : List Nat :=
  unsigned fns.length ++ List.replicate fns.length 0

def bodiesPayload (fns : List FunctionBody) : List Nat :=
  unsigned fns.length ++ fns.flatMap (encodeSized ∘ encodeBody)

private theorem short_unsigned (n : Nat) (h : n < 128) : unsigned n = [n] := by
  simp [unsigned, uleb, h]

private theorem map_type_indices (fns : List FunctionBody) :
    fns.map (fun _ => (0 : Nat)) = List.replicate fns.length 0 := by
  induction fns with
  | nil => rfl
  | cons fn rest ih => simp [ih, List.replicate_succ]

theorem decode_roundtrip (fns : List FunctionBody)
    (hn : 0 < fns.length) (hf : fns.length ≤ 33) (hv : BodiesValid 0 fns)
    (hb : (bodiesPayload fns).length < modulus) :
    decode (encodeModule fns (fns.length-1) true) = some fns := by
  have hu : fns.length < 128 := by omega
  have hindex : fns.length-1 < 128 := by omega
  have hlen : fns.length < modulus := by unfold modulus; omega
  have ht : (typePayload fns).length < modulus := by
    simp [typePayload, short_unsigned _ hu, modulus]; omega
  have ht' : wasmScalarType.length < modulus := by decide
  have hx : ([1,4,99,97,108,99,0,fns.length-1] : List Nat).length < modulus := by
    simp [modulus]
  have hp :
      encodeModule fns (fns.length-1) true = wasmMagic ++
        (wasmSection 1 wasmScalarType ++ (wasmSection 3 (typePayload fns) ++
          (wasmSection 5 wasmMemoryType ++
            (wasmSection 7 [1,4,99,97,108,99,0,fns.length-1] ++ wasmSection 10 (bodiesPayload fns))))) := by
    simp [encodeModule, typePayload, bodiesPayload, short_unsigned _ hindex, List.append_assoc,
      map_type_indices]
  have hfun := read_length_roundtrip fns.length (List.replicate fns.length 0) hlen
  have hcode := read_length_roundtrip fns.length (fns.flatMap (encodeSized ∘ encodeBody)) hlen
  have hframes := read_bodies_roundtrip fns 0 [] hv
  simp only [List.append_nil] at hframes
  have hm : wasmMagic.length = 8 := rfl
  have he : fns.length ≠ 0 := by omega
  have hn' : ¬fns.length > 33 := by omega
  rw [hp, decode, List.take_left' hm, List.drop_left' hm]
  have last := read_section_roundtrip 10 (bodiesPayload fns) [] hb
  simp only [List.append_nil, bodiesPayload] at last
  simp only [typePayload] at ht
  simp [read_section_roundtrip 1 _ _ ht', read_section_roundtrip 3 _ _ ht,
    read_section_roundtrip 5 _ _ (show wasmMemoryType.length < modulus by decide),
    read_section_roundtrip 7 _ _ hx, last, typePayload, bodiesPayload, hfun, hcode, he, hn', hframes]

private theorem sized_bytes (body : List Nat) (h : ByteList body) :
    ByteList (encodeSized body) :=
  (bytes_append _ _).2 ⟨unsigned_bytes _ _, h⟩

private theorem section_bytes (id : Nat) (body : List Nat) (hi : id < 256) (h : ByteList body) :
    ByteList (wasmSection id body) := by
  exact (bytes_cons _ _).2 ⟨hi, sized_bytes body h⟩

theorem sized_bodies_bytes (fns : List FunctionBody) (index : Nat) (hv : BodiesValid index fns) :
    ByteList (fns.flatMap (encodeSized ∘ encodeBody)) := by
  induction fns generalizing index with
  | nil => exact bytes_nil
  | cons fn rest ih =>
    have ⟨_, validCode, _, _, validRest⟩ := hv
    have header : ByteList (if fn.locals = 0 then [0] else 1 :: (unsigned fn.locals ++ [127])) := by
      split <;> simp [bytes_append, bytes_cons, bytes_nil, unsigned, unsigned_bytes]
    have body : ByteList (encodeBody fn) := by
      simp [encodeBody, bytes_append, bytes_cons, bytes_nil, header, instruction_list_bytes _ validCode]
    exact (bytes_append _ _).2 ⟨sized_bytes (encodeBody fn) body, ih (index+1) validRest⟩

theorem encoded_module_bytes (fns : List FunctionBody) (entry : Nat) (hv : BodiesValid 0 fns) :
    ByteList (encodeModule fns entry true) := by
  have body := sized_bodies_bytes fns 0 hv
  have zeroes : ByteList (List.replicate fns.length 0) := by
    intro byte mem
    have eq : byte = 0 := List.eq_of_mem_replicate mem
    simp [eq]
  simp [encodeModule, bytes_append, bytes_cons, bytes_nil, section_bytes, wasmMagic, wasmScalarType, wasmMemoryType,
    unsigned, unsigned_bytes, map_type_indices, zeroes, body]

theorem decoded_module_bytes (fns : List FunctionBody)
    (hn : 0 < fns.length) (hf : fns.length ≤ 33) (hv : BodiesValid 0 fns)
    (hb : (bodiesPayload fns).length < modulus) :
    decode ((bytesOf (encodeModule fns (fns.length-1) true)).data.toList.map UInt8.toNat) = some fns := by
  have asBytes :
      ((bytesOf (encodeModule fns (fns.length-1) true)).data.toList.map UInt8.toNat) =
        encodeModule fns (fns.length-1) true := by
    simp only [bytesOf, List.toList_toArray, List.map_map]
    calc
      _ = (encodeModule fns (fns.length-1) true).map id := by
        apply List.map_congr_left
        intro b h
        exact UInt8.toNat_ofNat_of_lt' (encoded_module_bytes fns (fns.length-1) hv b h)
      _ = _ := List.map_id _
  rw [asBytes, decode_roundtrip fns hn hf hv hb]

theorem execute_append (x y : Nat) (calls : List (Nat → Nat → Option Nat))
    (before after : List Instr) (state : State Nat) :
    execute x y calls (before ++ after) state =
      (execute x y calls before state).bind (execute x y calls after) := by
  induction before generalizing state with
  | nil => simp [execute]
  | cons i code ih =>
    cases state with
    | mk locals stack =>
      cases i with
      | x | y | lit _ | localGet _ | memoryCell _ _ =>
        simp [execute, ih, Option.bind_assoc]
      | trap => simp [execute]
      | localSet _ | branch _ _ =>
        cases stack <;> simp [execute, ih, Option.bind_assoc] <;> split <;> simp only [Option.bind_assoc]
      | add | mul | eq | lt | call _ =>
        cases stack with
        | nil => simp [execute]
        | cons b stack => cases stack <;> simp [execute, ih, Option.bind_assoc] <;> split <;> simp only [Option.bind_assoc]

end Canonical.Frames
