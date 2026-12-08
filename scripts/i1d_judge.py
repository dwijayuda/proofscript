"""Judge one I1d submission in an EXTERNALLY isolated, no-secret sandbox.

No model invocation or sandbox creation is performed by this script. Do not
run unreviewed agent code on your host, or in repository CI with credentials.
The ordinary Lean arm gets no ProofScript imports in its submitted modules;
the trusted judge uses the approved library for audit only.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
from i1d_agent_eval import ROOT, TASKS, digest, load, vectors, statement, M
from proofscript_i1c import git, lean_env

def call(args, cwd, *, stdin=None, timeout=600):
    env=os.environ.copy()
    for k in ("LEAN_PATH","LEAN_SRC_PATH","LEAN_SYSROOT","ELAN_TOOLCHAIN"):
        env.pop(k,None)
    result=subprocess.run(args,cwd=cwd,input=stdin,text=True,stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE,env=env,timeout=timeout,check=False)
    if result.returncode:
        raise ValueError("COMMAND_FAILED "+str(args[0])+"\n"+result.stdout[-8000:]+"\n"+result.stderr[-8000:])
    return result.stdout

def file_bytes(folder,name):
    p=folder/name
    if p.is_symlink() or not p.is_file() or p.stat().st_size>262144:
        raise ValueError("INVALID_SUBMISSION_FILE "+name)
    return p.read_bytes()

def precheck(raw, arm, proof=False):
    # Defense in depth, NOT a Lean parser or a security boundary. Trusted
    # reviewer + externally isolated execution are still required.
    s=raw.decode("utf8",errors="strict")
    if re.search(r"\b(sorry|admit|axiom|unsafe|extern|implemented_by|run_cmd|initialize|macro|elab|syntax)\b|#eval|#reduce|#print",s):
        raise ValueError("PROHIBITED_SOURCE_COMMAND")
    for line in s.splitlines():
        if re.match(r"^\s*import\s+",line):
            names=line.split()[1:]
            if any(not (n=="Lean" or n.startswith(("Lean.","Std.","Init.")) or n in ("Std","Init") or (proof and n=="Trial")) for n in names):
                raise ValueError("UNAPPROVED_IMPORT "+line)
    return s

def inputs(t, rows):
    return [[int(v) for v in a] for a,_ in rows]

def expected(rows):
    return [int(w) for _,w in rows]

def c_results(source,entry,t,rows,tmp):
    # Run compiled code in a separate child; don't import it into the
    # trusted judge process. External isolation is required even here.
    library=tmp/(entry+".so")
    call(["gcc","-std=c11","-pedantic","-O2","-shared","-fPIC",str(source),"-o",str(library)],tmp)
    child=r"""
import ctypes,json,sys
lib,entry,sig,ret=sys.argv[1:]
types={'b':ctypes.c_bool,'w':ctypes.c_uint32}
fn=getattr(ctypes.CDLL(lib),entry)
fn.argtypes=[types[t] for t in sig]
fn.restype=types[ret]
for a in json.load(sys.stdin):
    print(int(fn(*a)))
"""
    raw=call([sys.executable,"-c",child,str(library),entry,t["sig"],t["ret"]],tmp,stdin=json.dumps(inputs(t,rows)))
    return [int(x) for x in raw.splitlines()]

def node_results(bundle,target,t,rows,tmp):
    driver=tmp/"runner.mjs"
    driver.write_text(r"""
import fs from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const [file,target,sig,ret,input]=process.argv.slice(2);
const fn=target==='js'?(await import(pathToFileURL(file))).ps_run:
 (await WebAssembly.instantiate(await fs.readFile(file))).instance.exports.ps_run;
for(const row of JSON.parse(await fs.readFile(input,'utf8'))){
 const args=target==='js'?row.map((v,i)=>sig[i]==='b'?Boolean(v):v):row;
 const v=fn(...args);
 if(ret==='b'){
   if(target==='js'&&typeof v!=='boolean'||target==='wasm'&&v!==0&&v!==1)throw Error('bad bool');
   console.log(Number(v));
 } else {
   if(!Number.isInteger(v))throw Error('bad word');
   if(target==='js'&&(v<0||v>0xffffffff))throw Error('bad word range');
   console.log(target==='wasm'?v>>>0:v);
 }
}
""")
    inp=tmp/"input.json";inp.write_text(json.dumps(inputs(t,rows)))
    artifact=bundle/("artifact.mjs" if target=="js" else "artifact.wasm")
    raw=call(["node",str(driver),str(artifact),target,t["sig"],t["ret"],str(inp)],tmp)
    return [int(x) for x in raw.splitlines()]

def lean_results(t,rows,tmp):
    inp=tmp/"input.csv"
    inp.write_text("\n".join(",".join(map(str,row)) for row in inputs(t,rows))+"\n")
    bind=",".join("some "+n for n in t["args"])
    args=" ".join(f"({n} == 1)" if k=="b" else f"(BitVec.ofNat 32 {n})" for n,k in zip(t["args"],t["sig"]))
    expr=f"Trial.solution {args}"
    val=f"(if {expr} then (1 : Nat) else 0)" if t["ret"]=="b" else f"({expr}).toNat"
    driver=tmp/"RuntimeJudge.lean"
    driver.write_text("import Trial\n"
        "def main (args : List String) : IO Unit := do\n"
        "  let [input] := args | throw (IO.userError \"expected input file\")\n"
        "  let raw ← IO.FS.readFile input\n"
        "  for line in raw.splitOn \"\\n\" do\n"
        "    unless line.isEmpty do\n"
        "      match (line.splitOn \",\").map String.toNat? with\n"
        f"      | [{bind}] => IO.println {val}\n"
        "      | _ => throw (IO.userError \"malformed judge input\")\n")
    # lean_env's output is printed, so use an equivalent fixed shell command
    # to collect exact observed output (not candidate self-reported values).
    out=call(["lake","env","bash","-c",'export LEAN_PATH="$1:$LEAN_PATH"; shift; exec "$@"',
              "judge",str(tmp),"lean","--root="+str(tmp),"--run",str(driver),str(inp)],ROOT)
    return [int(x) for x in out.splitlines()]

def exact_theorem(t,tmp):
    bind,goal=statement(t)
    driver=tmp/"ProofJudge.lean"
    driver.write_text("import TrialProof\nimport ProofScript.Admission\n"
        f"example {bind} : {goal} := Trial.correct {' '.join(t['args'])}\n"
        "open Lean Meta Elab Command in\n"
        "run_cmd liftTermElabM do\n"
        "  for n in [\x60\x60Trial.solution,\x60\x60Trial.correct] do\n"
        "    ProofScript.Admission.audit n\n"
        "    if (Lean.Compiler.getImplementedBy? (← getEnv) n).isSome || Lean.isExtern (← getEnv) n then\n"
        "      throwError \"I1D_JUDGE_OVERRIDE {n}\"\n"
        "  logInfo \"I1D_JUDGE_EXACT_THEOREM_PASS\"\n")
    lean_env(ROOT,tmp,"lean","--root="+str(tmp),"-o",str(tmp/"ProofJudge.olean"),str(driver))
    lean_env(ROOT,tmp,"leanchecker","--fresh","ProofJudge")

def export(t,tmp):
    # Disposable local clone at the exact judge revision; no remote network.
    # Candidate modules must already be reviewed and the whole judge isolated.
    repo=tmp/"checkout"
    rev=git("rev-parse","HEAD").decode().strip()
    call(["git","clone","--no-hardlinks","--no-checkout",str(ROOT),str(repo)],tmp)
    call(["git","checkout","--detach",rev],repo)
    source="tests/i1d/Trial.lean"
    shutil.copyfile(tmp/"Trial.lean",repo/source)
    shutil.copyfile(tmp/"TrialProof.lean",repo/"tests/i1d/TrialProof.lean")
    call(["git","add",source,"tests/i1d/TrialProof.lean"],repo)
    call(["git","-c","user.name=I1d isolated judge","-c","user.email=judge@example.invalid",
          "commit","-m","isolated reviewed task submission"],repo)
    localrev=call(["git","rev-parse","HEAD"],repo).strip()
    args=["--revision",localrev,"--source",source,"--scope","Trial","--declaration","Trial.solution"]
    cli=[sys.executable,str(repo/"scripts/proofscript_i1c.py")]
    bundle=tmp/"bundle"
    for mode in ("check","emit","verify"):
        print(call(cli+[mode]+args+([] if mode=="check" else ["--bundle",str(bundle)]),repo),end="")
    return bundle

def judge(t,arm,folder):
    rows=vectors(t)
    want=expected(rows)
    out={"functional_pass":False,"proof_pass":None if arm=="conventional" else False,
         "portability_pass":False if arm=="proofscript" else None,
         "source_bytes":None,"proof_bytes":None,"artifact_bytes":None,
         "oracle_cases":len(rows),"failures":[]}
    def test(label,fn):
        try:
            fn()
        except (AssertionError,ValueError,OSError,subprocess.SubprocessError) as e:
            out["failures"].append({"gate":label,"diagnostic":str(e)[-12000:]})
            return False
        return True
    def match(raw):
        assert raw==want,"ORACLE_MISMATCH "+str(next(((i,a,b) for i,(a,b) in enumerate(zip(raw,want)) if a!=b),("length",len(raw),len(want))))
    with tempfile.TemporaryDirectory(prefix="i1d-isolated-judge-") as td:
        tmp=Path(td)
        if arm=="conventional":
            raw=file_bytes(folder,"solution.c")
            out["source_bytes"]=len(raw)
            (tmp/"solution.c").write_bytes(raw)
            out["functional_pass"]=test("c11_oracle",lambda:match(c_results(tmp/"solution.c","solution",t,rows,tmp)))
            return out
        source=file_bytes(folder,"Trial.lean")
        proof=file_bytes(folder,"TrialProof.lean")
        out["source_bytes"],out["proof_bytes"]=len(source),len(proof)
        (tmp/"Trial.lean").write_text(precheck(source,arm))
        (tmp/"TrialProof.lean").write_text(precheck(proof,arm,True))
        if not test("source_compile",lambda:lean_env(ROOT,tmp,"lean","--root="+str(tmp),"-o",str(tmp/"Trial.olean"),str(tmp/"Trial.lean"))):
            return out
        out["functional_pass"]=test("lean_oracle",lambda:match(lean_results(t,rows,tmp)))
        if test("proof_compile",lambda:lean_env(ROOT,tmp,"lean","--root="+str(tmp),"-o",str(tmp/"TrialProof.olean"),str(tmp/"TrialProof.lean"))):
            out["proof_pass"]=test("exact_theorem_fresh_replay",lambda:exact_theorem(t,tmp))
        if arm=="proofscript":
            def portable():
                bundle=export(t,tmp)
                match(c_results(bundle/"artifact.c","ps_run",t,rows,tmp))
                match(node_results(bundle,"js",t,rows,tmp))
                match(node_results(bundle,"wasm",t,rows,tmp))
                out["artifact_bytes"]=sum((bundle/p).stat().st_size for p in ("artifact.c","artifact.mjs","artifact.wasm"))
            out["portability_pass"]=test("independent_three_target_replay",portable)
    return out

def trusted_smoke():
    # Author-controlled synthetic case, deliberately outside all 30 held-out
    # tasks. These are judge regression fixtures, not independent agent trials.
    t={"id":"S00","args":["enabled","left","right"],"sig":"bww","ret":"b",
       "oracle":"enabled and left==right","spec":"enabled = true ∧ left = right"}
    source="""import Lean
namespace Trial
def solution (enabled : Bool) (left right : BitVec 32) : Bool :=
  if enabled then decide (left = right) else false
end Trial
"""
    proof="""import Trial
namespace Trial
theorem correct (enabled : Bool) (left right : BitVec 32) :
    solution enabled left right = true ↔ (enabled = true ∧ left = right) := by
  cases enabled <;> simp [solution]
end Trial
"""
    with tempfile.TemporaryDirectory(prefix="i1d-trusted-smoke-") as td:
        folder=Path(td)
        (folder/"Trial.lean").write_text(source)
        (folder/"TrialProof.lean").write_text(proof)
        (folder/"solution.c").write_text("#include <stdint.h>\n_Bool solution(_Bool enabled, uint32_t left, uint32_t right) { return enabled && left == right; }\n")
        for arm in ("conventional","lean","proofscript"):
            got=judge(t,arm,folder)
            assert got["functional_pass"] is True,got
            assert got["proof_pass"] is (None if arm=="conventional" else True),got
            assert got["portability_pass"] is (True if arm=="proofscript" else None),got
            print("I1D_JUDGE_SMOKE_PASS",arm,json.dumps(got,sort_keys=True),flush=True)
        (folder/"solution.c").write_text("#include <stdint.h>\n_Bool solution(_Bool enabled, uint32_t left, uint32_t right) { return 0; }\n")
        bad=judge(t,"conventional",folder)
        assert bad["functional_pass"] is False and any(f["gate"]=="c11_oracle" for f in bad["failures"]),bad
        (folder/"TrialProof.lean").write_text("import Trial\nnamespace Trial\ntheorem correct (enabled : Bool) (left right : BitVec 32) : True := True.intro\nend Trial\n")
        bad=judge(t,"lean",folder)
        assert bad["functional_pass"] is True and bad["proof_pass"] is False and any(f["gate"]=="exact_theorem_fresh_replay" for f in bad["failures"]),bad
        print("I1D_JUDGE_NEGATIVE_PASS incorrect C result and weaker Lean theorem rejected",flush=True)
    print("I1D_JUDGE_SMOKE_COMPLETE author-controlled fixtures only; no actual agent runs",flush=True)
    return 0


def main():
    if sys.argv[1:]==["--trusted-smoke"]:
        return trusted_smoke()
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--task",required=True)
    p.add_argument("--arm",choices=("proofscript","lean","conventional"),required=True)
    p.add_argument("--submission",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--isolated-and-reviewed",action="store_true")
    a=p.parse_args()
    if not a.isolated_and_reviewed:
        p.error("external no-network/no-secret sandbox and source review required; flag is an attestation, not isolation")
    if any(k.endswith("_API_KEY") or k in ("GITHUB_TOKEN","GH_TOKEN","SSH_AUTH_SOCK") for k in os.environ):
        p.error("credential-bearing judge environment")
    t=next(t for t in load() if t["id"]==a.task)
    start=time.monotonic()
    result=judge(t,a.arm,a.submission.resolve())
    result.update(task=a.task,arm=a.arm,judge_seconds=time.monotonic()-start,
                  task_sha256=digest(TASKS.read_bytes()),judge_revision=git("rev-parse","HEAD").decode().strip())
    with a.output.open("x") as f:
        json.dump(result,f,sort_keys=True,indent=2)
    return 0 if result["functional_pass"] and result["proof_pass"] is not False and result["portability_pass"] is not False else 1

if __name__=="__main__":
    sys.exit(main())
