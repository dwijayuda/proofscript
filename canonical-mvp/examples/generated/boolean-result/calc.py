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
    return (1 if ltw(x,y) != 0 else (0 if eqw(x,y) != 0 else ltw(lit(2147483647),y)))
