"""Independent expected-value tests for the I1c candidate.

No Core evaluator, target printer or generated receipt is used as oracle.
All old T7 mutation gates are run separately by CI, unmodified.
"""
import ctypes
import json
import os
from pathlib import Path
import random
import shutil
import subprocess
import sys
import tempfile
from proofscript_i1c import (ROOT, ARTIFACTS, git, validate, workspace, execute,
    metadata, read_files, write_bundle, operation, run, verify_in_workspace, verify_snapshot, execute_many)

SOURCE = "tests/i1b/Sources.lean"
SCOPE = "I1bSources"
MASK = 0xffffffff
# Original source argument order, independent of certificate metadata.
CASES = {
    "zero": ("", "w", lambda: 0),
    "high": ("", "w", lambda: MASK),
    "truth": ("", "b", lambda: True),
    "falsehood": ("", "b", lambda: False),
    "done": ("", "u", lambda: None),
    "identity": ("w", "w", lambda x: x),
    "subtract": ("ww", "w", lambda x, y: (x-y)&MASK),
    "add": ("ww", "w", lambda x, y: (x+y)&MASK),
    "negate": ("b", "b", lambda x: not x),
    "equal": ("ww", "b", lambda x, y: x == y),
    "below": ("ww", "b", lambda x, y: x < y),
    "select": ("bww", "w", lambda b, x, y: x if b else y),
    "nested": ("ww", "w", lambda x, y: ((x-y)-(y+7))&MASK),
    "viaHelper": ("ww", "w", lambda x, y: (y-x+3)&MASK),
    "mixed": ("ubww", "w", lambda u,b,x,y: (x-y if not b else y-x)&MASK),
    "unitInput": ("u", "u", lambda u: None),
}
EDGES = [0,1,2,3,0x7ffffffe,0x7fffffff,0x80000000,0x80000001,0xfffffffd,0xfffffffe,MASK]
rng = random.Random(0x1c2025)
PAIRS = [(x,y) for x in EDGES for y in EDGES] + [(rng.getrandbits(32),rng.getrandbits(32)) for _ in range(512)]
assert len(PAIRS) == 633

def inputs(signature):
    result = []
    for x,y in PAIRS:
        for b in ([False, True] if "b" in signature else [False]):
            words = iter((x,y))
            result.append([next(words) if t == "w" else b if t == "b" else None for t in signature])
    if "w" not in signature:
        # No reason to multiply the genuinely finite domains.
        return [[False],[True]] if signature == "b" else [[None]] if signature == "u" else [[]]
    return result

def reject(label, thunk, diagnostics=None):
    try:
        thunk()
    except (ValueError, OSError, subprocess.SubprocessError) as e:
        if diagnostics is not None:
            assert isinstance(e, ValueError) and diagnostics in str(e), (label, e)
        print("I1C_REJECT", label, flush=True)
    else:
        raise AssertionError("accepted mutation " + label)

def oracle_runtime(bundles, tmp):
    rows = []
    total = 0
    for name,(sig,ret,oracle) in CASES.items():
        args = inputs(sig)
        expected = [oracle(*p) for p in args]
        rows.append({"name":name,"sig":sig,"ret":ret,"args":args,"expected":expected})
        total += len(args)
    ctypes_types = {"w":ctypes.c_uint32,"b":ctypes.c_bool,"u":ctypes.c_uint32}
    for cc in ("gcc","clang"):
        for opt in ("-O0","-O2"):
            for row in rows:
                name,sig,ret = row["name"],row["sig"],row["ret"]
                lib = tmp / f"{name}-{cc}-{opt}.so"
                run([cc,"-std=c11","-pedantic","-Wall","-Wextra",opt,"-shared","-fPIC",
                     str(bundles/name/"artifact.c"),"-o",str(lib)])
                fn = ctypes.CDLL(str(lib)).ps_run
                fn.argtypes = [ctypes_types[t] for t in sig]
                fn.restype = ctypes_types[ret]
                for args,want in zip(row["args"],row["expected"]):
                    got = fn(*[0 if a is None else a for a in args])
                    assert got == (0 if want is None else want),(cc,opt,name,args,got,want)
            print("I1C_RUNTIME_PASS",cc,opt,total,flush=True)
    cases = tmp / "runtime.json"
    cases.write_text(json.dumps(rows))
    for target,flags in [("js",[]),("js",["--jitless"]),("wasm",[]),
                         ("wasm",["--liftoff-only"]),("wasm",["--no-liftoff"])]:
        run(["node",*flags,str(ROOT/"tests/i1c/runtime.mjs"),str(bundles),str(cases),target])
    print("I1C_RUNTIME_TOTAL",total*9,"observations across 9 modes",flush=True)

def main():
    revision = git("rev-parse","HEAD").decode().strip()
    with tempfile.TemporaryDirectory(prefix="i1c-test-") as t:
        tmp = Path(t)
        bundles = tmp/"bundles"
        bundles.mkdir()
        # Producer and verifier have different clean archive workspaces and
        # each declaration has a fresh source/proof module directory.
        with workspace(revision) as producer:
            selections = [(SCOPE+"."+name,None) for name in CASES]
            results = execute_many(producer,SOURCE,SCOPE,selections,"emit")
            for name in CASES:
                decl = SCOPE+"."+name
                src = validate(revision,SOURCE,SCOPE,decl)
                files = results[decl]
                files["manifest.json"] = metadata(revision,SOURCE,SCOPE,decl,src,files)
                write_bundle(bundles/name,files)
                print("I1C_EMIT",decl,flush=True)
            growth = "tests/i1c/GrowthSource.lean"
            reject("pre-expansion let tower",lambda:execute(producer,growth,"GrowthSource","GrowthSource.tower","emit"),"PS_ARTIFACT_BUDGET")
        with workspace(revision) as verifier:
            selections = []
            for name in CASES:
                decl = SCOPE+"."+name
                src = validate(revision,SOURCE,SCOPE,decl)
                files = read_files(bundles/name)
                assert files["manifest.json"] == metadata(revision,SOURCE,SCOPE,decl,src,files)
                selections.append((decl,files))
            # Independent process, clean tracked snapshot, separately compiled
            # proof module and fresh kernel replay over every source certificate.
            replayed = execute_many(verifier,SOURCE,SCOPE,selections,"verify")
            for decl,files in selections:
                assert replayed[decl]["receipt.txt"] == files["receipt.txt"], decl
                print("I1C_REPLAY",decl,flush=True)
            print("I1C_BATCH_REPLAY_PASS",len(replayed), "named declarations", flush=True)
            files = read_files(bundles/"add")
            # Rehashed artifact mutations cannot pass the independent kernel
            # byte check. Call verifier directly to bypass the envelope check.
            for target in ARTIFACTS:
                for kind in ("append","truncate","flip"):
                    changed = dict(files)
                    raw = files[target]
                    changed[target] = raw+b"\0" if kind=="append" else raw[:-1] if kind=="truncate" else bytes([raw[0]^1])+raw[1:]
                    reject(target+" "+kind,lambda:execute(verifier,SOURCE,SCOPE,SCOPE+".add","verify",changed),"PS_ARTIFACT_BYTES")
            for target,old,new in [
                    ("artifact.c",b" + ",b" - "),
                    ("artifact.mjs",b" + ",b" - "),
                    ("artifact.wasm",b"\x6a\x0b",b"\x6b\x0b")]:
                changed = dict(files)
                assert old in changed[target], target
                changed[target] = changed[target].replace(old,new,1)
                src = validate(revision,SOURCE,SCOPE,SCOPE+".add")
                changed["manifest.json"] = metadata(revision,SOURCE,SCOPE,SCOPE+".add",src,changed)
                reject("rehash operator "+target,
                       lambda:verify_in_workspace(verifier,revision,SOURCE,SCOPE,SCOPE+".add",src,changed),
                       "PS_ARTIFACT_BYTES")
            reject("source substitution",lambda:execute(verifier,SOURCE,SCOPE,SCOPE+".subtract","verify",files),"PS_ARTIFACT_BYTES")
            reject("unauthorized source axiom",lambda:execute(verifier,SOURCE,SCOPE,SCOPE+".badAxiom","check"),"PS_AXIOM")
            # An otherwise authentic receipt swapped into another valid source
            # envelope is rejected by fresh regeneration, not by a hash alone.
            altered = dict(files)
            altered["receipt.txt"] = read_files(bundles/"subtract")["receipt.txt"]
            src = validate(revision,SOURCE,SCOPE,SCOPE+".add")
            altered["manifest.json"] = metadata(revision,SOURCE,SCOPE,SCOPE+".add",src,altered)
            reject("rehash proof replacement",lambda:verify_in_workspace(verifier,revision,SOURCE,SCOPE,SCOPE+".add",src,altered),"PS_RECEIPT_MISMATCH")
            # A same-behavior source identity swap must also fail, even when
            # all canonical bytes coincide. 'helper' is a distinct named def.
            sub = read_files(bundles/"subtract")
            sub["manifest.json"] = metadata(revision,SOURCE,SCOPE,SCOPE+".helper",src,sub)
            reject("equal behavior wrong named declaration",lambda:verify_in_workspace(verifier,revision,SOURCE,SCOPE,SCOPE+".helper",src,sub),"PS_RECEIPT_MISMATCH")
            # Real tracked dependency bytes, not just a forged manifest digest.
            # Check immediately at the first changed file; the freshly built
            # cache is never used for this mutation.
            dep = verifier/"ProofScript/Theory/Core.lean"
            original = dep.read_bytes()
            dep.write_bytes(original+b"\n-- changed helper closure\n")
            reject("physical dependency mutation",lambda:verify_snapshot(verifier,revision),"PS_SNAPSHOT_BLOB")
            dep.write_bytes(original)
        oracle_runtime(bundles,tmp)
        # Full public CLI path, including exact envelope comparison.
        sample = bundles/"add"
        source_bytes = validate(revision,SOURCE,SCOPE,SCOPE+".add")
        good = read_files(sample)
        reject("revision mutation",lambda:validate("0"*40,SOURCE,SCOPE,SCOPE+".add"),"PS_EXPECTED_REVISION")
        reject("source traversal",lambda:validate(revision,"../Sources.lean",SCOPE,SCOPE+".add"),"PS_SOURCE_PATH")
        reject("bundle traversal",lambda:read_files(bundles/".."/"bundles"/"add"),"PS_PATH_TRAVERSAL")
        reject("declaration injection",lambda:validate(revision,SOURCE,SCOPE,SCOPE+".add\n#eval 1"),"PS_DECLARATION")
        for key,value in [("source_sha256","0"*64),("tree","0"*40),("abi",{}),("declaration",SCOPE+".subtract"),("source_path","tests/i1c/GrowthSource.lean")]:
            m = json.loads(good["manifest.json"])
            m[key] = value
            (sample/"manifest.json").write_text(json.dumps(m,sort_keys=True,separators=(",",":"),ensure_ascii=True)+"\n")
            reject("envelope "+key,lambda:operation("verify",revision,SOURCE,SCOPE,SCOPE+".add",sample),"PS_MANIFEST_MISMATCH")
        (sample/"manifest.json").write_bytes(good["manifest.json"])
        artifact = sample/"artifact.c"
        artifact.unlink()
        artifact.symlink_to(bundles/"subtract"/"artifact.c")
        reject("symlink",lambda:read_files(sample),"PS_BUNDLE_FILE")
        artifact.unlink(); artifact.write_bytes(good["artifact.c"])
        (sample/"I1cDriver.olean").write_bytes(b"forged cache")
        reject("producer cache injection",lambda:read_files(sample),"PS_BUNDLE_LAYOUT")
        (sample/"I1cDriver.olean").unlink()
        artifact.write_bytes(b"x"*65537)
        reject("oversized artifact",lambda:read_files(sample),"PS_BUNDLE_SIZE")
        artifact.write_bytes(good["artifact.c"])
        full = tmp/"public"
        args = ["--revision",revision,"--source",SOURCE,"--scope",SCOPE,"--declaration",SCOPE+".add"]
        for mode in ("check","emit","verify"):
            run([sys.executable,str(ROOT/"scripts/proofscript_i1c.py"),mode,*args,
                 *([] if mode=="check" else ["--bundle",str(full)])])
        assert read_files(full)==good
        # Publish data-only evidence after all gates have succeeded. Never
        # archive or distribute generated build caches as verification evidence.
        evidence = ROOT/"i1c-bundles"
        if evidence.exists():
            raise ValueError("PS_EVIDENCE_EXISTS")
        shutil.copytree(bundles,evidence)
        shutil.copyfile(tmp/"runtime.json",evidence/"oracle.json")
        print("I1C_CANDIDATE_PASS 16 declarations, 48 artifacts, 633 pairs where applicable",flush=True)

if __name__ == "__main__":
    main()
