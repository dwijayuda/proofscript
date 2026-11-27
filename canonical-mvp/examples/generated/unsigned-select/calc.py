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
    return ((lit(0) if eqw(x,lit(0)) != 0 else add(y,lit(4294967295))) if ltw(x,y) != 0 else mul(x,lit(2)))
