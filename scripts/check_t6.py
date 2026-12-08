"""Finite differential tests of actual translated model ASTs, independent
integer oracle, and handwritten real C/JS/Wasm fixtures. Not artifact proof."""
import pathlib, random, subprocess, tempfile
root=pathlib.Path(__file__).resolve().parents[1]
edges=[0,1,2,3,0x7ffffffe,0x7fffffff,0x80000000,0x80000001,0xfffffffd,0xfffffffe,0xffffffff]
rng=random.Random(0x73e612)
pairs=[(x,y) for x in edges for y in edges]+[(rng.getrandbits(32),rng.getrandbits(32)) for _ in range(512)]
data="".join(f"{a} {b}\n" for a,b in pairs)
mask=0xffffffff
def expected(x,y):
    return [(x+1)&mask, (2*(x+1) if x<y else x-1)&mask,
            int(x<y),int(x<y),0,((x-y if x!=y else 7)+2+x)&mask,0,0]
oracle=[expected(x,y) for x,y in pairs]
def run(cmd):
    r=subprocess.run(cmd,cwd=root,input=data,text=True,capture_output=True,check=True)
    return [[int(x) for x in line.split()] for line in r.stdout.splitlines()]
def check(label,cmd,want):
    actual=run(cmd)
    assert len(actual)==len(want),(label,len(actual),len(want))
    for i,(a,b) in enumerate(zip(actual,want)):
        assert a==b,(label,pairs[i],a,b)
    print(f"T6_PROBE_PASS {label} {len(actual)} pairs; {sum(map(len,actual))} scalar results",flush=True)
check("Lean translated ASTs (C/JS/Wasm)",["lake","env","lean","--run","tests/t6/Probe.lean"],
      [[v for v in r for _ in range(3)] for r in oracle])
with tempfile.TemporaryDirectory(prefix="proofscript-t6-") as tmp:
    for cc in ("gcc","clang"):
        for opt in ("-O0","-O2"):
            exe=str(pathlib.Path(tmp)/"probe")
            subprocess.run([cc,"-std=c11","-Wall","-Wextra","-Werror","-pedantic",opt,
                            "tests/t6/scalar.c","-o",exe],cwd=root,check=True)
            check(f"{cc} {opt}",[exe],oracle)
for flags in ([],["--jitless"]):
    check("JS "+(" ".join(flags) or "default"),["node",*flags,"tests/t6/scalar.mjs","js"],oracle)
for flags in ([],["--liftoff-only"],["--no-liftoff"]):
    check("Wasm "+(" ".join(flags) or "default"),["node",*flags,"tests/t6/scalar.mjs","wasm"],oracle)
