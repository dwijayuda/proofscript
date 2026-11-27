def eqw (p : Nat × Nat) : Nat := if p.1 = p.2 then 1 else 0
def ltw (p : Nat × Nat) : Nat := if p.1 < p.2 then 1 else 0
def lit (n : Nat) : Nat := n % 4294967296
def add (p : Nat × Nat) : Nat := (p.1 + p.2) % 4294967296
def mul (p : Nat × Nat) : Nat := (p.1 * p.2) % 4294967296
def calculate (x y : Nat) : Nat := (if eqw (x, lit (0)) != 0 then 0 else (if ltw (y, x) != 0 then 0 else 1))

-- x is a requested amount and y is the available budget, both unsigned.
theorem approves_positive_affordable_request (x y : Nat) :
    calculate x y = (if 0 < x ∧ x ≤ y then 1 else 0) := by
  by_cases hx : x = 0
  · simp [calculate, eqw, ltw, lit, hx]
  · by_cases h : y < x
    · have h' : ¬(0 < x ∧ x ≤ y) := by omega
      simp [calculate, eqw, ltw, lit, hx, h, h']
    · have h' : 0 < x ∧ x ≤ y := by omega
      simp [calculate, eqw, ltw, lit, hx, h, h']

#print axioms approves_positive_affordable_request
