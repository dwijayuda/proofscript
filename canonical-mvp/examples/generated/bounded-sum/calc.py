def eqw(a,b):
    return int(a == b)
def ltw(a,b):
    return int(a < b)
def lit(n):
    return n % 4294967296
def add(a,b):
    return (a+b) % 4294967296
def mul(a,b):
    return (a*b) % 4294967296
def calc(x,y):
    return add(add(add(add(lit(0),(x if eqw(lit(0),lit(0)) != 0 else (y if eqw(lit(0),lit(1)) != 0 else lit(0)))),(x if eqw(lit(1),lit(0)) != 0 else (y if eqw(lit(1),lit(1)) != 0 else lit(0)))),(x if eqw(lit(2),lit(0)) != 0 else (y if eqw(lit(2),lit(1)) != 0 else lit(0)))),(x if eqw(lit(3),lit(0)) != 0 else (y if eqw(lit(3),lit(1)) != 0 else lit(0))))
