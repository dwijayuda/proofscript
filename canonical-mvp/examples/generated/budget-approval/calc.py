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
    return (0 if eqw(x,lit(0)) != 0 else (0 if ltw(y,x) != 0 else 1))
