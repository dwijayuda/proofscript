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
    return add(y,(y if ltw(add(mul(x,lit(3)),y),y) != 0 else add(mul(x,lit(3)),y)))
