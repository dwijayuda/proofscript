def eqw (p : Nat × Nat) : Nat := if p.1 = p.2 then 1 else 0
def ltw (p : Nat × Nat) : Nat := if p.1 < p.2 then 1 else 0
def lit (n : Nat) : Nat := n % 4294967296
def add (p : Nat × Nat) : Nat := (p.1 + p.2) % 4294967296
def mul (p : Nat × Nat) : Nat := (p.1 * p.2) % 4294967296
def calculate (x y : Nat) : Nat := (if ltw (x, y) != 0 then (if eqw (x, lit (0)) != 0 then lit (0) else add (y, lit (4294967295))) else mul (x, lit (2)))
