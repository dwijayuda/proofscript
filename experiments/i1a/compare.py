"""Common independent integer oracle. No theorem or admission claim."""
import pathlib, re, sys
MASK=(1<<32)-1
EDGE=(0,1,2,2147483647,2147483648,4294967294,4294967295)
def expected(x,y):
    return ((x+y)&MASK,(x-y)&MASK,int(x<y),x if x<y else (x-y)&MASK,2*(x+y)&MASK)
def compare_text(log):
    actual={}
    for l in pathlib.Path(log).read_text().splitlines():
        if l.startswith("RESULT "):
            x,y,*out=map(int,l.split()[1:])
            assert (x,y) not in actual
            actual[x,y]=tuple(out)
    assert set(actual)=={(x,y) for x in EDGE for y in EDGE},len(actual)
    for (x,y),out in actual.items():assert out==expected(x,y),((x,y),out,expected(x,y))
    print("I1A_MATCHED_PASS 49 pairs 245 results")
def veir_program():
    # Ground inputs, actual independently interpreted MLIR. All cases in one module.
    lines=['"builtin.module"() ({']
    out=[];types=[]
    lines.append('  "func.func"() <{sym_name = "main", function_type = () -> ('+
        ', '.join(['i32','i32','i1','i32','i32']*49)+')}> ({')
    for i,(x,y) in enumerate((x,y) for x in EDGE for y in EDGE):
        a,b,p,m,l,d,t=[f"%{c}{i}" for c in "abpmldt"]
        def signed(n):return n if n<2**31 else n-2**32
        for v,n in [(a,x),(b,y)]:lines.append(f'    {v} = "arith.constant"() <{{ "value" = {signed(n)} : i32 }}> : () -> i32')
        lines += [f'    {p} = "arith.addi"({a}, {b}) : (i32, i32) -> i32',
            f'    {m} = "arith.subi"({a}, {b}) : (i32, i32) -> i32',
            f'    {l} = "arith.cmpi"({a}, {b}) <{{ "predicate" = 6 : i64 }}> : (i32, i32) -> i1',
            f'    {d} = "arith.select"({l}, {a}, {m}) : (i1, i32, i32) -> i32',
            f'    {t} = "arith.addi"({p}, {p}) : (i32, i32) -> i32']
        out.extend([p,m,l,d,t]);types.extend(["i32","i32","i1","i32","i32"])
    lines += ['    "func.return"('+', '.join(out)+') : ('+', '.join(types)+') -> ()','  }) : () -> ()','}) : () -> ()']
    print("\n".join(lines))
def compare_veir(log):
    text=pathlib.Path(log).read_text()
    m=re.search(r"Program output: #\[(.*?)\]",text,re.S)
    assert m,text[-2000:]
    v=[int(x,16) for x in re.findall(r"0x([0-9a-fA-F]+)#(?:32|1)\b",m.group(1))]
    want=[v for x in EDGE for y in EDGE for v in expected(x,y)]
    assert v==want,(len(v),len(want))
    print("I1A_MATCHED_PASS 49 pairs 245 results")
if __name__=="__main__":
    if sys.argv[1]=="generate-veir":veir_program()
    elif sys.argv[1]=="compare-veir":compare_veir(sys.argv[2])
    else:compare_text(sys.argv[2])
