"""Independent adversarial audit of T7 emitted artifacts and replay boundary.
This parser/interpreter is an empirical cross-check, NOT a verified parser.
It is not allowed to consult the source registry, Core evaluator or printers."""
import pathlib, sys, tempfile, random, subprocess
from replay_t7 import ROOT, FIXTURES, paths, read_bundle, evidence, verify_revision, MAX_FILE
MASK=2**32-1
class Reader:
    def __init__(self, data): self.data=bytes(data); self.i=0
    def byte(self):
        if self.i>=len(self.data): raise ValueError("unexpected EOF")
        b=self.data[self.i];self.i+=1;return b
    def expect(self,n):
        if self.byte()!=n: raise ValueError("wrong tag")
    def take(self,n):
        if n<0 or self.i+n>len(self.data):raise ValueError("length")
        b=self.data[self.i:self.i+n];self.i+=n;return b
    def done(self):
        if self.i!=len(self.data):raise ValueError("trailing data")
    def leb(self,signed=False):
        x=0
        for i in range(5):
            b=self.byte()
            if i==4:
                if b&128:raise ValueError("overlong LEB")
                if signed and not (b<8 or 120<=b<128):raise ValueError("signed unused bits")
                if not signed and b>=16:raise ValueError("unsigned unused bits")
            x|=(b&127)<<(7*i)
            if not b&128:
                if signed and b&64:x-=1<<(7*(i+1))
                if not ((-2**31<=x<2**31) if signed else (0<=x<=MASK)):
                    raise ValueError("integer range")
                return x&MASK if signed else x
        raise ValueError("LEB")
    def section(self,n):
        self.expect(n);return Reader(self.take(self.leb()))
def parse_seq(r, stop, depth=0):
    if depth>128:raise ValueError("nesting")
    code=[]
    while True:
        op=r.byte()
        if op in stop:return code,op
        if op in (0x20,0x21):code.append((op,r.leb()))
        elif op==0x41:code.append((op,r.leb(True)))
        elif op in (0x1a,0x6a,0x6b,0x46,0x49,0x45):code.append((op,))
        elif op==4:
            ty=r.byte()
            if ty not in (0x40,0x7f):raise ValueError("block type")
            a,_=parse_seq(r,{5},depth+1)
            b,_=parse_seq(r,{11},depth+1)
            code.append((op,ty,a,b))
        else:raise ValueError("unsupported opcode")
def parse(data):
    r=Reader(data)
    if r.take(8)!=b"\0asm\x01\0\0\0":raise ValueError("magic")
    s=r.section(1);s.expect(1);s.expect(0x60)
    n=s.leb()
    if n>100 or s.take(n)!=b"\x7f"*n:raise ValueError("parameters")
    k=s.leb()
    if k>1 or s.take(k)!=b"\x7f"*k:raise ValueError("results")
    s.done()
    s=r.section(3);s.expect(1);s.expect(0);s.done()
    s=r.section(7);s.expect(1);s.expect(6)
    if s.take(6)!=b"ps_run":raise ValueError("name")
    s.expect(0);s.expect(0);s.done()
    s=r.section(10);s.expect(1);b=Reader(s.take(s.leb()));s.done();b.expect(0)
    code,_=parse_seq(b,{11});b.done();r.done()
    return n,k,code
def execute(code,locals_,stack):
    for ins in code:
        op=ins[0]
        if op==0x20:stack.append(locals_[ins[1]])
        elif op==0x21:locals_[ins[1]]=stack.pop()
        elif op==0x41:stack.append(ins[1])
        elif op==0x1a:stack.pop()
        elif op==0x45:stack.append(int(stack.pop()==0))
        elif op==4:
            cond=stack.pop()
            inner=[]
            execute(ins[2] if cond else ins[3],locals_,inner)
            if len(inner)!=(ins[1]==0x7f):raise ValueError("block arity")
            stack.extend(inner)
        else:
            b,a=stack.pop(),stack.pop()
            stack.append({0x6a:lambda:(a+b)&MASK,0x6b:lambda:(a-b)&MASK,
                          0x46:lambda:int(a==b),0x49:lambda:int(a<b)}[op]())
def invoke(module,args):
    n,k,code=module
    if len(args)!=n or any(not 0<=a<=MASK for a in args):raise ValueError("arguments")
    stack=[]
    execute(code,list(args),stack)
    if len(stack)!=k:raise ValueError("result arity")
    return stack[0] if k else None
def reject(fn):
    try:fn()
    except (ValueError,FileNotFoundError):return
    raise AssertionError("mutation accepted")
def main(bundle):
    # Separate decoder is given only observed file bytes, not target ASTs.
    modules={f:parse(paths(bundle,f,"wasm")[0].read_bytes()) for f in FIXTURES}
    edges=[0,1,2,127,128,0x7fffffff,0x80000000,0x80000001,MASK]
    rng=random.Random(0x83e8)
    pairs=[(a,b) for a in edges for b in edges]+[(rng.getrandbits(32),rng.getrandbits(32)) for _ in range(512)]
    for x,y in pairs:
        actual=[invoke(modules["inc"],[x]),invoke(modules["update"],[x,y]),
            invoke(modules["below"],[x,y]),invoke(modules["allowed"],[1,x,y]),
            invoke(modules["allowed"],[0,x,y]),invoke(modules["unit"],[0,x]),
            invoke(modules["nested"],[x,y])]
        want=[(x+1)&MASK,(2*(x+1) if x<y else x-1)&MASK,
            int(x<y),int(x<y),0,None,((x-y if x!=y else 7)+2+x)&MASK]
        assert actual==want,(x,y,actual,want)
    print(f"T8_INDEPENDENT_WASM_PASS {len(pairs)} pairs {7*len(pairs)} results",flush=True)
    original=paths(bundle,"inc","wasm")[0].read_bytes()
    # Fixed canonical header and code lengths; arithmetic swap valid, different result.
    wrong=original[:-2]+b"\x6b\x0b"
    assert invoke(parse(wrong),[0])==MASK
    malformed=[original+b"\0",original[:-1],b"\xff"+original[1:],
               original[:9]+b"\x80"+original[10:],original[:-3]+b"\x08"+original[-2:],
               original[:-2]+b"\xff\x0b"]
    for m in malformed:reject(lambda:parse(m))
    print("T8_INDEPENDENT_WASM_MUTATIONS 6 malformed rejected; valid wrong opcode distinguished",flush=True)
    # Exercise signed terminal-byte rules for extremes independently of printer.
    for data,v in [(b"\x80\x80\x80\x80\x78",0x80000000),(b"\xff\xff\xff\xff\x7f",MASK),
                   (b"\xff\xff\xff\xff\x07",0x7fffffff)]:
        q=Reader(data);assert q.leb(True)==v;q.done()
    # Replay never consumes producer proof source. Reject symlink and over-limit file.
    with tempfile.TemporaryDirectory(prefix="proofscript-t8-") as tmp:
        d=pathlib.Path(tmp)
        (d/"big").write_bytes(b"x"*(MAX_FILE+1))
        reject(lambda:read_bundle(d,"big"))
        (d/"link").symlink_to(ROOT/"lean-toolchain")
        reject(lambda:read_bundle(d,"link"))
        (d/"sub").symlink_to(ROOT,target_is_directory=True)
        reject(lambda:read_bundle(d,"sub/lean-toolchain"))
        reject(lambda:read_bundle(d,str(ROOT/"lean-toolchain")))
        reject(lambda:evidence(bundle,[("invalid","wasm")]))
    # Verify actual revision; producer proof file deliberately not trusted.
    verify_revision(bundle)
    print("T8_REPLAY_HARDENING_PASS 5 negative host adapter checks",flush=True)
if __name__=="__main__":
    main(pathlib.Path(sys.argv[1]))
