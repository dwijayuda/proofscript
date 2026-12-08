"""I2a candidate: exact revision, named source, separate profile, fresh replay.

Uses frozen I1c snapshot/path and bounded IO helpers without altering them.
The only executable input is the explicitly reviewed tracked Lean source.
Bundle files are inert bytes; no untrusted proofs are imported.
"""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import proofscript_i1c as old

PROFILE = "PS-Scalar-Shared-0.2 / I2a candidate v1"
FORMAT = "proofscript-i2a-candidate-v1"

def receipt_abi(receipt, declaration):
    head = receipt.decode("utf-8", errors="strict").splitlines()[:4]
    if len(head) != 4 or head[0] != PROFILE or head[1] != "source=" + declaration:
        raise ValueError("PS_SHARED_RECEIPT_PROFILE_OR_SOURCE")
    # Reuse frozen bounded signature parser after explicitly checking profile.
    view = ("\n".join(["PS-Scalar-0.1 / I1c candidate v1", *head[1:]])+"\n").encode()
    return old.receipt_abi(view)

def metadata(revision, source, scope, declaration, source_bytes, files):
    abi = {**old.ABI, **receipt_abi(files["receipt.txt"],declaration)}
    abi["budget"] = "I2a: arity 16, source depth 128, conservative IR nodes 4096, slots 1024, bytes 65536; original admission limits"
    return (json.dumps({
        "format": FORMAT,
        "revision": revision,
        "tree": old.git("rev-parse",revision+"^{tree}").decode().strip(),
        "source_path": source, "source_sha256": old.sha(source_bytes),
        "scope": scope, "declaration": declaration,
        "toolchain": old.git("show",revision+":lean-toolchain").decode().strip(),
        "abi": abi, "files": {name:old.sha(files[name]) for name in (*old.ARTIFACTS,"receipt.txt")}
    },sort_keys=True,separators=(",",":"),ensure_ascii=True)+"\n").encode()

def execute_many(root, source, scope, selections, mode):
    if mode not in ("check","emit","verify"):
        raise ValueError("PS_MODE")
    names = [n for n,_ in selections]
    if not names or len(names)>32 or len(set(names))!=len(names):
        raise ValueError("PS_BATCH_SELECTION")
    if not old.NAME.fullmatch(scope) or any(not old.NAME.fullmatch(n) or not n.startswith(scope+".") for n in names):
        raise ValueError("PS_DECLARATION")
    with tempfile.TemporaryDirectory(prefix="i2a-work-",dir=root) as tmp:
        d=Path(tmp)
        old.lean_env(root,d,"lean","-o",str(d/"I2aInput.olean"),str(root/source))
        lines=["import ProofScript.Shared.Pipeline","import I2aInput",
               "open Lean Meta Elab Command","set_option maxRecDepth 100000",
               "set_option maxHeartbeats 8000000"]
        outputs={}
        for i,(name,files) in enumerate(selections):
            folder=d/str(i)
            folder.mkdir()
            out=folder/"data"
            out.mkdir()
            receipt=folder/"receipt.txt"
            if mode=="verify":
                for f in old.ARTIFACTS:
                    data=files[f]
                    if len(data)>old.LIMITS[f]:
                        raise ValueError("PS_BUNDLE_SIZE")
                    (out/f).write_bytes(data)
                args=f"{old.lean_string(out)} {old.lean_string(receipt)}"
            elif mode=="emit":
                args=old.lean_string(out)
                receipt=out/"receipt.txt"
            else:
                args=old.lean_string(receipt)
            outputs[name]=(out,receipt)
            lines+=["run_cmd liftTermElabM do",
                f"  ProofScript.Shared.Pipeline.{mode} "+chr(96)+scope+" "+chr(96)+name+" "+args]
        driver=d/"I2aDriver.lean"
        driver.write_text("\n".join(lines)+"\n")
        old.lean_env(root,d,"lean","-o",str(d/"I2aDriver.olean"),str(driver))
        old.lean_env(root,d,"leanchecker","--fresh","I2aDriver")
        results={}
        for name,(out,receipt) in outputs.items():
            r={"receipt.txt":receipt.read_bytes()}
            if mode=="emit":
                r.update({f:(out/f).read_bytes() for f in old.ARTIFACTS})
            if any(len(data)>old.LIMITS[f] for f,data in r.items()):
                raise ValueError("PS_OUTPUT_SIZE")
            receipt_abi(r["receipt.txt"],name)
            results[name]=r
        return results

def operation(mode, revision, source, scope, declaration, bundle=None):
    source_bytes=old.validate(revision,source,scope,declaration)
    files=old.read_files(bundle) if mode=="verify" else None
    if files is not None and files["manifest.json"]!=metadata(revision,source,scope,declaration,source_bytes,files):
        raise ValueError("PS_SHARED_MANIFEST_MISMATCH")
    with old.workspace(revision) as root:
        if (root/source).read_bytes()!=source_bytes:
            raise ValueError("PS_SOURCE_MISMATCH")
        old.run(["lake","build","ProofScript.Shared.Pipeline"],root)
        result=execute_many(root,source,scope,[(declaration,files)],mode)[declaration]
    if mode=="verify" and result["receipt.txt"]!=files["receipt.txt"]:
        raise ValueError("PS_SHARED_RECEIPT_MISMATCH")
    if mode=="emit":
        result["manifest.json"]=metadata(revision,source,scope,declaration,source_bytes,result)
        old.write_bundle(bundle,result)
    return result

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("check","emit","verify"))
    for f in ("revision","source","scope","declaration"):
        p.add_argument("--"+f,required=True)
    p.add_argument("--bundle",type=Path)
    a=p.parse_args()
    if (a.mode=="check")!=(a.bundle is None):
        p.error("emit/verify require --bundle; check does not accept it")
    try:
        operation(a.mode,a.revision,a.source,a.scope,a.declaration,a.bundle)
    except (ValueError,OSError,subprocess.SubprocessError) as e:
        print("PS_SHARED_REFUSED",e,file=sys.stderr)
        return 1
    print("PS_SHARED_"+a.mode.upper()+"_PASS",a.declaration)
    return 0

if __name__=="__main__":
    sys.exit(main())
