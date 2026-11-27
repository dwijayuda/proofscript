def eqw (p : Nat × Nat) : Nat := if p.1 = p.2 then 1 else 0
def ltw (p : Nat × Nat) : Nat := if p.1 < p.2 then 1 else 0
def lit (n : Nat) : Nat := n % 4294967296
def add (p : Nat × Nat) : Nat := (p.1 + p.2) % 4294967296
def mul (p : Nat × Nat) : Nat := (p.1 * p.2) % 4294967296
def calculate (x y : Nat) : Nat := (if eqw (x, lit (0)) != 0 then 0 else (if ltw (y, x) != 0 then 0 else 1))
