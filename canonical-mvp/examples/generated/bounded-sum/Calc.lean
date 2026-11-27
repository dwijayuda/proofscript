def eqw (p : Nat × Nat) : Nat := if p.1 = p.2 then 1 else 0
def ltw (p : Nat × Nat) : Nat := if p.1 < p.2 then 1 else 0
def lit (n : Nat) : Nat := n % 4294967296
def add (p : Nat × Nat) : Nat := (p.1 + p.2) % 4294967296
def mul (p : Nat × Nat) : Nat := (p.1 * p.2) % 4294967296
def calculate (x y : Nat) : Nat := add (add (add (add (lit (0), (if eqw (lit (0), lit (0)) != 0 then x else (if eqw (lit (0), lit (1)) != 0 then y else lit (0)))), (if eqw (lit (1), lit (0)) != 0 then x else (if eqw (lit (1), lit (1)) != 0 then y else lit (0)))), (if eqw (lit (2), lit (0)) != 0 then x else (if eqw (lit (2), lit (1)) != 0 then y else lit (0)))), (if eqw (lit (3), lit (0)) != 0 then x else (if eqw (lit (3), lit (1)) != 0 then y else lit (0))))
