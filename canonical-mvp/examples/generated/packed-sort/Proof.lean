def eqw (p : Nat × Nat) : Nat := if p.1 = p.2 then 1 else 0
def ltw (p : Nat × Nat) : Nat := if p.1 < p.2 then 1 else 0
def lit (n : Nat) : Nat := n % 4294967296
def add (p : Nat × Nat) : Nat := (p.1 + p.2) % 4294967296
def mul (p : Nat × Nat) : Nat := (p.1 * p.2) % 4294967296
def calculate (x y : Nat) : Nat := (if ltw (x, y) != 0 then add (x, mul (y, lit (65536))) else add (y, mul (x, lit (65536))))

-- The low 16 bits hold the smaller input, the high 16 bits the larger.
theorem packed_sorted_pair (x y : Nat) (hx : x < 65536) (hy : y < 65536) :
    calculate x y = min x y + 65536 * max x y := by
  by_cases h : x < y
  · have hxy : x ≤ y := Nat.le_of_lt h
    have hm : y * 65536 < 4294967296 := by omega
    have ha : x + y * 65536 < 4294967296 := by omega
    simp [calculate, ltw, h, add, mul, lit, Nat.mod_eq_of_lt hm,
      Nat.mod_eq_of_lt ha, Nat.min_eq_left hxy, Nat.max_eq_right hxy] <;> omega
  · have hyx : y ≤ x := by omega
    have hm : x * 65536 < 4294967296 := by omega
    have ha : y + x * 65536 < 4294967296 := by omega
    simp [calculate, ltw, h, add, mul, lit, Nat.mod_eq_of_lt hm,
      Nat.mod_eq_of_lt ha, Nat.min_eq_right hyx, Nat.max_eq_left hyx] <;> omega

#print axioms packed_sorted_pair
