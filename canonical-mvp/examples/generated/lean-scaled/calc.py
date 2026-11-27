def lit(n):
    return n % 4294967296
def add(a,b):
    return (a+b) % 4294967296
def mul(a,b):
    return (a*b) % 4294967296
def calc(x,y):
    return add(mul(x,lit(17)),y)
