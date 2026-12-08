"""Pilot domain + exact artifact replay + independently specified native integration.

No Core evaluator or artifact-derived oracle. Reuses the approved I1c API unchanged.
Trusted CI only: never compile or execute arbitrary agent-provided sources here.
"""
import ctypes
import hashlib
import itertools
import json
from pathlib import Path
import random
import shutil
import tempfile
from proofscript_i1c import (ROOT, ARTIFACTS, git, validate, workspace, execute_many,
    metadata, read_files, write_bundle, lean_env, run)

SOURCE = "tests/i1d/Rules.lean"
DOMAIN = "tests/i1d/Domain.lean"
SCOPE = "I1dRules"
M = 0xffffffff
EDGES = [0,1,2,3,4,5,0x7fffffff,0x80000000,0xfffffffe,0xffffffff,100]
rng = random.Random(0x1d2026)
PAIRS = list(itertools.product(EDGES,repeat=2)) + [(rng.getrandbits(32),rng.getrandbits(32)) for _ in range(512)]
assert len(PAIRS) == 633
BOOLS = [False,True]

# Independent natural-number and Boolean specifications.
def permission(a,b,admin,actor,owner):
    return a and not b and (admin or actor == owner)

def reserve(s,c,q):
    return s-q if s <= c and q <= s else s

def eligibility(member,blocked,d,q,quota):
    return member and not blocked and 1 <= d <= 4 and 0 < q <= quota

def inputs():
    ps = [list(bits)+[x,y] for bits in itertools.product(BOOLS,repeat=3) for x,y in PAIRS]
    rs = [[s,c,q] for s,q in PAIRS for c in sorted({0,s,max(0,s-1),M})]
    es = [[member,b,d,q,quota] for member,b in itertools.product(BOOLS,repeat=2)
          for d in [0,1,2,3,4,5,M] for q,quota in PAIRS]
    specs = [("permission","bbbww","b",ps,permission),("reserve","www","w",rs,reserve),
             ("eligibility","bbwww","b",es,eligibility)]
    rules = [dict(name=n,sig=s,ret=r,args=args,expected=[f(*a) for a in args]) for n,s,r,args,f in specs]
    scenarios = []
    # Balanced explicit success and denial cases, random counts/owners, and edge
    # capacity states. A scenario is an isolated request, not a database txn.
    for i,(s,q) in enumerate(PAIRS):
        for bits in [(True,False,False,True),(True,False,True,True),
                     (False,False,True,True),(True,True,True,True),
                     (True,False,False,False)]:
            a,b,admin,member=bits
            actor,owner=(i,i if i%2==0 else i+1)
            p=[a,b,admin,actor,owner]
            e=[member,b,(i%6),q,max(q-1,0) if i%3==0 else M]
            r=[s,M if i%3 else max(0,s-1),q]
            allowed,eligible=permission(*p),eligibility(*e)
            scenarios.append(dict(permission=p,eligibility=e,reserve=r,
                                  permitted=allowed,eligible=eligible,
                                  stock=reserve(*r) if allowed and eligible else s))
    assert any(x["stock"]<x["reserve"][0] for x in scenarios)
    assert any(not x["permitted"] for x in scenarios)
    return {"rules":rules,"scenarios":scenarios}

def check_domain(root):
    d=root/".i1c-work"
    d.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="i1d-domain-",dir=d) as t:
        folder=Path(t)
        lean_env(root,folder,"lean","-o",str(folder/"I1dRules.olean"),str(root/SOURCE))
        lean_env(root,folder,"lean","-o",str(folder/"I1dDomain.olean"),str(root/DOMAIN))
        lean_env(root,folder,"leanchecker","--fresh","I1dDomain")
    print("I1D_DOMAIN_FRESH_REPLAY_PASS",flush=True)

def check_domain_mutants(root):
    """Compile actual wrong source variants, then require independent theorem
    and concrete witness refusal. Mutants are private temporary files, never
    admitted into or published from a trusted source revision."""
    original=(root/SOURCE).read_text()
    variants=[
      ("permission_block", "if blocked then false", "if blocked then true",
       "permission true true true 7 7 = false"),
      ("reserve_underflow", "else if below stock quantity then stock", "else if below stock quantity then stock - quantity",
       "reserve 0 100 1 = 0"),
      ("eligibility_boundary", "else if below 4 decile then false", "else if below 5 decile then false",
       "eligibility true false 5 1 1 = false"),
    ]
    for label,old,new,witness in variants:
        assert old in original
        with tempfile.TemporaryDirectory(prefix="i1d-domain-mutant-",dir=root/".i1c-work") as t:
            d=Path(t)
            source=d/"I1dRules.lean"
            source.write_text(original.replace(old,new,1))
            lean_env(root,d,"lean","-o",str(d/"I1dRules.olean"),str(source))
            probe=d/"Witness.lean"
            probe.write_text("import I1dRules\nopen I1dRules\nexample : "+witness+" := by decide\n")
            try:
                lean_env(root,d,"lean",str(probe))
            except ValueError as e:
                assert "PS_LEAN_FAILURE" in str(e) and "error:" in str(e) and "decide" in str(e),str(e)
            else:
                raise AssertionError("wrong domain witness accepted "+label)
            try:
                lean_env(root,d,"lean","-o",str(d/"I1dDomain.olean"),str(root/DOMAIN))
            except ValueError as e:
                assert "PS_LEAN_FAILURE" in str(e) and "error:" in str(e) and "Domain.lean" in str(e),str(e)
            else:
                raise AssertionError("wrong domain proof accepted "+label)
            print("I1D_DOMAIN_MUTANT_REJECT",label,flush=True)


def c_host(bundles, tmp, data):
    types={"w":ctypes.c_uint32,"b":ctypes.c_bool}
    for cc,opt in itertools.product(("gcc","clang"),("-O0","-O2")):
        calls={}
        for row in data["rules"]:
            name,sig,ret=row["name"],row["sig"],row["ret"]
            lib=tmp/f"{name}-{cc}-{opt}.so"
            run([cc,"-std=c11","-pedantic","-Wall","-Wextra",opt,"-shared","-fPIC",
                 str(bundles/name/"artifact.c"),"-o",str(lib)])
            fn=ctypes.CDLL(str(lib)).ps_run
            fn.argtypes=[types[t] for t in sig]
            fn.restype=types[ret]
            def call(*args,fn=fn,sig=sig):
                if len(args)!=len(sig) or not all(type(v) is bool if t=="b" else
                        type(v) is int and 0<=v<=M for v,t in zip(args,sig)):
                    raise ValueError("I1D_INPUT")
                return fn(*args)
            calls[name]=call
        count=0
        for row in data["rules"]:
            for a,w in zip(row["args"],row["expected"]):
                assert calls[row["name"]](*a)==w,(cc,opt,row["name"],a,w)
                count+=1
        for s in data["scenarios"]:
            p=calls["permission"](*s["permission"])
            e=calls["eligibility"](*s["eligibility"])
            stock=calls["reserve"](*s["reserve"]) if p and e else s["reserve"][0]
            assert (p,e,stock)==(s["permitted"],s["eligible"],s["stock"])
            count+=3
        for name,args in [("reserve",[-1,1,1]),("reserve",[2**32,1,1]),
                ("reserve",[1.5,1,1]),("reserve",[True,1,1]),("reserve",[1,1]),
                ("permission",[1,False,False,1,1])]:
            try:
                calls[name](*args)
            except ValueError as e:
                assert str(e)=="I1D_INPUT"
            else:
                raise AssertionError("invalid host input accepted")
        print("I1D_RUNTIME_PASS",cc,opt,count,"6 invalid inputs refused",flush=True)

def main():
    rev=git("rev-parse","HEAD").decode().strip()
    with tempfile.TemporaryDirectory(prefix="i1d-pilot-") as t:
        tmp=Path(t)
        bundles=tmp/"bundles"
        bundles.mkdir()
        data=inputs()
        names=[r["name"] for r in data["rules"]]
        src=validate(rev,SOURCE,SCOPE,SCOPE+"."+names[0])
        assert (ROOT/DOMAIN).read_bytes()==git("show",rev+":"+DOMAIN)
        with workspace(rev) as producer:
            check_domain(producer)
            selected=[(SCOPE+"."+n,None) for n in names]
            emitted=execute_many(producer,SOURCE,SCOPE,selected,"emit")
            for n in names:
                decl=SCOPE+"."+n
                files=emitted[decl]
                files["manifest.json"]=metadata(rev,SOURCE,SCOPE,decl,src,files)
                write_bundle(bundles/n,files)
        with workspace(rev) as verifier:
            check_domain(verifier)
            check_domain_mutants(verifier)
            selections=[]
            for n in names:
                decl=SCOPE+"."+n
                files=read_files(bundles/n)
                assert files["manifest.json"]==metadata(rev,SOURCE,SCOPE,decl,src,files)
                selections.append((decl,files))
            replayed=execute_many(verifier,SOURCE,SCOPE,selections,"verify")
            for decl,files in selections:
                assert replayed[decl]["receipt.txt"]==files["receipt.txt"]
                print("I1D_ARTIFACT_REPLAY_PASS",decl,flush=True)
        raw=tmp/"oracle.json"
        raw.write_text(json.dumps(data,separators=(",",":")))
        c_host(bundles,tmp,data)
        for target,flags in [("js",[]),("js",["--jitless"]),("wasm",[]),
                             ("wasm",["--liftoff-only"]),("wasm",["--no-liftoff"])]:
            run(["node",*flags,str(ROOT/"tests/i1d/runtime.mjs"),str(bundles),str(raw),target])
        observations=sum(len(r["args"]) for r in data["rules"])+3*len(data["scenarios"])
        evidence=ROOT/"i1d-evidence"
        evidence.mkdir()
        shutil.copytree(bundles,evidence/"bundles")
        shutil.copyfile(raw,evidence/"oracle.json")
        sha=lambda b:hashlib.sha256(b).hexdigest()
        (evidence/"domain-binding.json").write_text(json.dumps({
            "revision":rev,"rules":sha(src),"domain":sha(git("show",rev+":"+DOMAIN)),
            "manifests":{n:sha((bundles/n/"manifest.json").read_bytes()) for n in names},
            "domain_fresh_replays":2,"domain_theorems":11,"runtime_observations":observations*9,
            "note":"Trusted CI evidence envelope; not a signature or a new semantic theorem."
        },sort_keys=True,indent=2)+"\n")
        print("I1D_PILOT_PASS",3,"rules",9,"artifacts",observations*9,"observations",flush=True)

if __name__=="__main__":
    main()
