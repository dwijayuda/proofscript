"""Emit, independently replay, mutate exact files, and execute emitted files.
Runtime validation is separate from theorem checking."""
import pathlib, tempfile, shutil, subprocess, random, sys
from replay_t7 import ROOT, PATHS, FIXTURES, TARGETS, paths, replay, verify_closure, revision_record, verify_revision, evidence
edges=[0,1,2,3,0x7ffffffe,0x7fffffff,0x80000000,0x80000001,0xfffffffd,0xfffffffe,0xffffffff]
rng=random.Random(0x73e7)
pairs=[(a,b) for a in edges for b in edges]+[(rng.getrandbits(32),rng.getrandbits(32)) for _ in range(512)]
data="".join(f"{a} {b}\n" for a,b in pairs)
mask=0xffffffff
oracle=[[(x+1)&mask,(2*(x+1) if x<y else x-1)&mask,int(x<y),int(x<y),0,0,((x-y if x!=y else 7)+2+x)&mask] for x,y in pairs]
def run(cmd,**kw):
    return subprocess.run(cmd,cwd=ROOT,check=True,**kw)
def runtime(label,cmd):
    r=run(cmd,input=data,text=True,capture_output=True)
    actual=[list(map(int,l.split())) for l in r.stdout.splitlines()]
    assert len(actual)==len(oracle),(label,len(actual))
    for i,(a,b) in enumerate(zip(actual,oracle)):
        assert a==b,(label,pairs[i],a,b)
    print(f"T7_RUNTIME_PASS {label}: {len(actual)} pairs, {sum(map(len,actual))} results",flush=True)
with tempfile.TemporaryDirectory(prefix="proofscript-t7-") as tmp:
    root=pathlib.Path(tmp)
    bundle=root/"bundle"
    run(["lake","env","lean","--run","tests/t7/Emit.lean",str(bundle)])
    (bundle/"revision.txt").write_bytes(revision_record())
    run([sys.executable,"scripts/replay_t7.py",str(bundle)])
    # Mutation tests: use fresh replay proof of false, not merely a process failure.
    for t in TARGETS:
        a,m=paths(bundle,"inc",t)
        original=a.read_bytes()
        a.write_bytes(original+b"\0")
        replay(bundle,[("inc",t)],reject=True)
        a.write_bytes(original)
        a.write_bytes(original[:-1])
        replay(bundle,[("inc",t)],reject=True)
        a.write_bytes(original)
        print("T7_MUTANT_REJECTED append/truncate",t,flush=True)
    for t,old,new in [
        ("c",b" + ",b" - "),("js",b" + ",b" - "),("wasm",b"\x6a\x0b",b"\x6b\x0b")]:
        a,_=paths(bundle,"inc",t); original=a.read_bytes()
        assert old in original
        a.write_bytes(original.replace(old,new,1))
        replay(bundle,[("inc",t)],reject=True);a.write_bytes(original)
        print("T7_MUTANT_REJECTED operator",t,flush=True)
    _,m=paths(bundle,"update","c");original=m.read_bytes()
    for old,new in [(b"sourceUpdate",b"sourceInc"),(b"update_certificate",b"inc_certificate"),
                    (b"sourceInc,ProofScript.Core.sourceBelow",b"sourceBelow"),
                    (b"-O0|-O2",b"-O3"),(b"uint32_t unsigned int",b"uint32_t signed int"),
                    (b"sufficient resources",b"unlimited resources"),
                    (b"9f5967e956d186d39732c4e97c53f59f6d078ca3",b"0"*40)]:
        assert old in original
        m.write_bytes(original.replace(old,new,1));replay(bundle,[("update","c")],reject=True)
        print("T7_MUTANT_REJECTED manifest",old.decode(),flush=True)
    m.write_bytes(original)
    # Swap complete valid bundle for another source under same expected selection.
    a,m=paths(bundle,"inc","js");original=a.read_bytes();meta=m.read_bytes()
    a2,m2=paths(bundle,"update","js");a.write_bytes(a2.read_bytes());m.write_bytes(m2.read_bytes())
    replay(bundle,[("inc","js")],reject=True);a.write_bytes(original);m.write_bytes(meta)
    print("T7_MUTANT_REJECTED wrong source bundle",flush=True)
    # Verify actual local closure contents against approved Git object, not just manifest strings.
    copy=root/"closure"
    for p in PATHS:
        dst=copy/p;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(ROOT/p,dst)
    p7=pathlib.Path('ProofScript/Theory/Artifact.lean')
    (copy/p7).parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(ROOT/p7,copy/p7)
    verify_closure(copy)
    p=copy/"ProofScript/Theory/Core.lean"
    p.write_bytes(p.read_bytes().replace(b"def sourceInc (x : Word) : Word := x + 1",b"def sourceInc (x : Word) : Word := x - 1"))
    try:verify_closure(copy)
    except ValueError:print("T7_MUTANT_REJECTED actual helper closure",flush=True)
    else:raise AssertionError("helper mutation accepted")
    rev=bundle/"revision.txt";original=rev.read_bytes()
    rev.write_bytes(original+b"changed\n")
    try:verify_revision(bundle)
    except ValueError:print("T7_MUTANT_REJECTED reviewed revision envelope",flush=True)
    else:raise AssertionError("revision mutation accepted")
    rev.write_bytes(original)
    # Repeat independent positive replay after restoring all emitted artifacts.
    run([sys.executable,"scripts/replay_t7.py",str(bundle)])
    (bundle/'Replay.lean').write_text(evidence(bundle,[(f,t) for f in FIXTURES for t in TARGETS]))
    # Compile the emitted C files unchanged. Macro rename of export is a
    # harness linking step, not a theorem about preprocessing/native code.
    for cc in ("gcc","clang"):
        for opt in ("-O0","-O2"):
            objects=[]
            for f in FIXTURES:
                p,_=paths(bundle,f,"c");o=root/(f+".o")
                run([cc,"-std=c11","-Wall","-Wextra","-pedantic",opt,"-Dps_run=ps_"+f,"-c",str(p),"-o",str(o)])
                objects.append(str(o))
            exe=root/"probe"
            run([cc,"-std=c11",opt,"tests/t7/runtime.c",*objects,"-o",str(exe)])
            runtime(cc+" "+opt,[str(exe)])
    for flags in ([],["--jitless"]):
        runtime("JS "+(" ".join(flags) or "default"),["node",*flags,"tests/t7/runtime.mjs",str(bundle),"js"])
    for flags in ([],["--liftoff-only"],["--no-liftoff"]):
        runtime("Wasm "+(" ".join(flags) or "default"),["node",*flags,"tests/t7/runtime.mjs",str(bundle),"wasm"])
    # Publish a reproducible evidence snapshot within CI, no production CLI.
    output=ROOT/"t7-evidence"
    if output.exists():shutil.rmtree(output)
    shutil.copytree(bundle,output)
    print("T7_ALL_PASS 18 artifacts; independent kernel replay; 19 mutation cases; 9 runtime modes",flush=True)
