"""I2a named-source corpus and adversarial gate (trusted reviewed inputs only).

No oracle derives from Core, generated output or receipt. Reuses frozen I1c/I1d
independent runtime vectors and runners, with extra independently specified cases.
Clean archived producer and verifier, distinct fresh proof modules. Batch failure
is fatal; no publishing partial results.
"""
import json
from pathlib import Path
import tempfile
import shutil
import proofscript_i1c as old
import i2a_replay as ps
import check_i1c as scalar
import check_i1d as pilot

M = 0xffffffff
FRESH = {
    "combine": ("bww","w",lambda b,x,y: (2*(x-y if b else x+y))&M),
    "isSmall": ("ww","b",lambda x,y: ((x+y)&M)>=x),
    "unitValue": ("w","u",lambda x: None),
    "shadowing": ("w","w",lambda x: 2),
    "nestedRhs": ("ww","w",lambda x,y:(2*x+7-y)&M),
    "joinAfter": ("bww","w",lambda b,x,y: ((x if b else y)-x)&M),
    "joinInArm": ("bww","w",lambda b,x,y:(2*(x-y if b else y-x)+7)&M),
    "boolJoin": ("bww","b",lambda b,x,y:not (x==y if b else x<y)),
    "unitJoin": ("bw","u",lambda b,x: None),
    "repeated": ("ww","w",lambda x,y:(3*(x-y))&M),
    "separated": ("bww","w",lambda b,x,y:((x-y) if b else (y-x))&M),
    "mixedScope": ("ubww","w",lambda u,b,x,y:((x+y if b else x-y)+x)&M)
}
assert len(FRESH)==12

def reject(label, thunk, diagnostic):
    try:
        thunk()
    except ValueError as e:
        assert diagnostic in str(e),(label,str(e))
        print("I2A_REJECT",label,flush=True)
    else:
        raise AssertionError("accepted "+label)

def build(root):
    old.run(["lake","build","ProofScript.Shared.Pipeline"],root)

def emit_group(root,rev,source,scope,names,bundles):
    results=ps.execute_many(root,source,scope,[(scope+"."+n,None) for n in names],"emit")
    for n in names:
        name=scope+"."+n
        src=old.validate(rev,source,scope,name)
        files=results[name]
        files["manifest.json"]=ps.metadata(rev,source,scope,name,src,files)
        old.write_bundle(bundles/n,files)
        print("I2A_CORPUS_EMIT",name,flush=True)

def replay_group(root,rev,source,scope,names,bundles):
    selections=[]
    for n in names:
        name=scope+"."+n
        files=old.read_files(bundles/n)
        src=old.validate(rev,source,scope,name)
        assert files["manifest.json"]==ps.metadata(rev,source,scope,name,src,files)
        selections.append((name,files))
    results=ps.execute_many(root,source,scope,selections,"verify")
    for name,files in selections:
        assert results[name]["receipt.txt"]==files["receipt.txt"],name
        print("I2A_CORPUS_REPLAY",name,flush=True)

def mutate(root,rev,bundles):
    source="tests/i2a/Named.lean"
    scope="I2aNamed"
    name=scope+".combine"
    files=old.read_files(bundles/"combine")
    src=old.validate(rev,source,scope,name)
    # Nine byte-level mutations, with fresh manifest hashes to ensure the
    # verifier rejects the actual bytes rather than just stale metadata.
    count=0
    for target in old.ARTIFACTS:
        for kind in ("append","truncate","flip"):
            raw=files[target]
            changed=dict(files)
            changed[target]=raw+b"\0" if kind=="append" else raw[:-1] if kind=="truncate" else bytes([raw[0]^1])+raw[1:]
            changed["manifest.json"]=ps.metadata(rev,source,scope,name,src,changed)
            reject(target+" "+kind,lambda:ps.execute_many(root,source,scope,[(name,changed)],"verify"),"PS_SHARED_BYTES")
            count+=1
    # Semantic/scope mutations use meaningful substitutions, not only malformed bytes.
    # The canonical printer emits these strings/opcodes on the combine fixture.
    for target,before,after,label in [
            ("artifact.c",b" - ",b" + ","wrong operator C"),
            ("artifact.mjs",b" - ",b" + ","wrong operator JS"),
            ("artifact.wasm",b"\x6b",b"\x6a","wrong operator Wasm"),
            ("artifact.c",b"return r0;",b"return 0;","wrong result C"),
            ("artifact.mjs",b"return r0;",b"return 0;","wrong result JS")]:
        assert before in files[target],(target,label)
        changed=dict(files)
        changed[target]=changed[target].replace(before,after,1)
        changed["manifest.json"]=ps.metadata(rev,source,scope,name,src,changed)
        reject(label,lambda:ps.execute_many(root,source,scope,[(name,changed)],"verify"),"PS_SHARED_BYTES")
        count+=1
    # Wrong source, unsupported profile and receipt identity are separate checks.
    reject("wrong named source",lambda:ps.execute_many(root,source,scope,[(scope+".joinAfter",files)],"verify"),"PS_SHARED_BYTES")
    count+=1
    reject("legacy profile receipt",lambda:old.receipt_abi(files["receipt.txt"]),"PS_RECEIPT_ABI")
    count+=1
    other=old.read_files(bundles/"joinAfter")
    altered=dict(files)
    altered["receipt.txt"]=other["receipt.txt"]
    reject("wrong receipt identity",lambda:ps.metadata(rev,source,scope,name,src,altered),"PS_SHARED_RECEIPT_PROFILE_OR_SOURCE")
    count+=1
    print("I2A_CORPUS_MUTATIONS_PASS",count,flush=True)

def main():
    rev=old.git("rev-parse","HEAD").decode().strip()
    evidence=old.ROOT/"i2a-corpus-evidence"
    evidence.mkdir()
    bundles=evidence/"bundles"
    bundles.mkdir()
    data=pilot.inputs()
    groups=[(scalar.SOURCE,scalar.SCOPE,list(scalar.CASES)),
            (pilot.SOURCE,pilot.SCOPE,[r["name"] for r in data["rules"]]),
            ("tests/i2a/Named.lean","I2aNamed",list(FRESH))]
    assert sum(len(ns) for _,_,ns in groups)==31
    with old.workspace(rev) as producer:
        build(producer)
        for source,scope,names in groups:
            emit_group(producer,rev,source,scope,names,bundles)
    with old.workspace(rev) as verifier:
        build(verifier)
        for source,scope,names in groups:
            replay_group(verifier,rev,source,scope,names,bundles)
        mutate(verifier,rev,bundles)
    with tempfile.TemporaryDirectory(prefix="i2a-native-") as t:
        tmp=Path(t)
        (tmp/"scalar").mkdir()
        (tmp/"fresh").mkdir()
        (tmp/"pilot").mkdir()
        scalar.oracle_runtime(bundles,tmp/"scalar")
        # Reuse exactly the frozen vector generator and runner, with
        # the independent fresh specification above. Restore original cases.
        original=scalar.CASES
        try:
            scalar.CASES=FRESH
            scalar.oracle_runtime(bundles,tmp/"fresh")
        finally:
            scalar.CASES=original
        raw=evidence/"pilot-oracle.json"
        raw.write_text(json.dumps(data,separators=(",",":")))
        pilot.c_host(bundles,tmp/"pilot",data)
        for target,flags in [("js",[]),("js",["--jitless"]),("wasm",[]),
                             ("wasm",["--liftoff-only"]),("wasm",["--no-liftoff"])]:
            old.run(["node",*flags,str(old.ROOT/"tests/i1d/runtime.mjs"),str(bundles),str(raw),target])
    count=sum(len(scalar.inputs(sig)) for sig,_,_ in FRESH.values())*9
    print("I2A_FRESH_NATIVE_TOTAL",count,"observations",flush=True)
    print("I2A_CORPUS_PASS",31,"named declarations",93,"artifacts; all 9 native modes",flush=True)

if __name__=="__main__":
    main()
