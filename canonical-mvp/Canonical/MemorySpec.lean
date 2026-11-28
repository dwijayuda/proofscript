import Canonical.FrameCorrectness

namespace Canonical.MemorySpec

abbrev Bytes := Nat → Nat

def pageSize : Nat := 65536

-- Little-endian i32 memory operations at alignment four and offset zero.
-- The Wasm byte-width bounds check precedes either operation.
def store (memory : Bytes) (address value : Nat) : Option Bytes :=
  if address + 4 ≤ pageSize then
    let word := value % modulus
    some (fun i =>
      if i = address then word % 256
      else if i = address+1 then word / 256 % 256
      else if i = address+2 then word / 65536 % 256
      else if i = address+3 then word / 16777216 % 256
      else memory i)
  else none

def load (memory : Bytes) (address : Nat) : Option Nat :=
  if address + 4 ≤ pageSize then
    some (memory address + 256 * memory (address+1) + 65536 * memory (address+2) +
      16777216 * memory (address+3))
  else none

theorem loads_just_stored_word (memory : Bytes) (address value : Nat)
    (h : address+4 ≤ pageSize) :
    ((store memory address value).bind (fun next => load next address)) = some (value % modulus) := by
  have decompose :
    value % modulus % 256 + 256 * (value % modulus / 256 % 256) +
      65536 * (value % modulus / 65536 % 256) +
      16777216 * (value % modulus / 16777216 % 256) = value % modulus := by
    unfold modulus
    omega
  simpa [store, load, h] using decompose

theorem write_preserves_outside (memory : Bytes) (address value i : Nat)
    (h : i < address ∨ address+4 ≤ i) (next : Bytes)
    (written : store memory address value = some next) :
    next i = memory i := by
  unfold store at written
  split at written
  · cases Option.some.inj written
    have a0 : i ≠ address := by omega
    have a1 : i ≠ address+1 := by omega
    have a2 : i ≠ address+2 := by omega
    have a3 : i ≠ address+3 := by omega
    simp [a0, a1, a2, a3]
  · contradiction

theorem cell_in_page (second : Bool) :
    cellAddress second % 4 = 0 ∧ cellAddress second + 4 ≤ pageSize := by
  cases second <;> decide

theorem cell_preserves_word (memory : Bytes) (second : Bool) (value : Nat)
    (h : value < modulus) :
    ((store memory (cellAddress second) value).bind
      (fun next => load next (cellAddress second))) = some value := by
  rw [loads_just_stored_word _ _ _ (cell_in_page second).2, Nat.mod_eq_of_lt h]

theorem page_overflow_traps (memory : Bytes) (address : Nat) (h : pageSize < address+4) :
    load memory address = none := by simp [load, Nat.not_le.mpr h]

end Canonical.MemorySpec
