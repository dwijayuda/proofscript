"""Judge one I1d submission in an EXTERNALLY isolated, no-secret sandbox.

No model invocation or sandbox creation is performed by this script. Do not
run unreviewed agent code on your host, or in repository CI with credentials.
The ordinary Lean arm gets no ProofScript imports in its submitted modules;
the trusted judge uses the approved library for audit only.
"""
import argparse
import contextlib
import io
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
from i1d_agent_eval import ROOT, TASKS, canonical, digest, load, vectors, statement, M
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
    # Share only the trusted producer baseline; compile source/driver and
    # freshly replay the kernel separately for check and emit. Verify still
    # independently archives and rebuilds its workspace via the public CLI.
    producer = r"""
import sys,time
from pathlib import Path
sys.path.insert(0, str(Path.cwd()/"scripts"))
from proofscript_i1c import validate, workspace, execute, metadata, write_bundle
rev,source,scope,decl,dest=sys.argv[1:]
src=validate(rev,source,scope,decl)
start=time.monotonic()
with workspace(rev) as root:
    if (root/source).read_bytes()!=src:
        raise ValueError("PS_SOURCE_MISMATCH")
    print("I1D_PRODUCER_BASELINE_SECONDS",time.monotonic()-start,flush=True)
    checked=execute(root,source,scope,decl,"check")
    print("PS_CHECK_PASS",decl,flush=True)
    emitted=execute(root,source,scope,decl,"emit")
    if checked["receipt.txt"]!=emitted["receipt.txt"]:
        raise ValueError("I1D_CHECK_EMIT_RECEIPT_MISMATCH")
    emitted["manifest.json"]=metadata(rev,source,scope,decl,src,emitted)
write_bundle(Path(dest),emitted)
print("PS_EMIT_PASS",decl,flush=True)
print("I1D_PRODUCER_SHARED_BASELINE_PASS",time.monotonic()-start,flush=True)
"""
    start=time.monotonic()
    print(call([sys.executable,"-c",producer,localrev,source,"Trial","Trial.solution",str(bundle)],repo),end="")
    t=time.monotonic()
    print(call(cli+["verify"]+args+["--bundle",str(bundle)],repo),end="")
    print("I1D_INDEPENDENT_VERIFIER_SECONDS",time.monotonic()-t,flush=True)
    print("I1D_EXPORT_TOTAL_SECONDS",time.monotonic()-start,flush=True)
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
        if not test("source_review_precheck",lambda:(tmp/"Trial.lean").write_text(precheck(source,arm))):
            return out
        if not test("proof_review_precheck",lambda:(tmp/"TrialProof.lean").write_text(precheck(proof,arm,True))):
            return out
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
                out["bundle_files"]={p.name:{"sha256":digest(p.read_bytes()),"bytes":p.stat().st_size} for p in sorted(bundle.iterdir())}
                out["artifact_manifest"]=json.loads((bundle/"manifest.json").read_text())
            out["portability_pass"]=test("independent_three_target_replay",portable)
    return out

PREFLIGHT_TASK={"id":"S00","args":["enabled","left","right"],"sig":"bww","ret":"b",
                "oracle":"enabled and left==right","spec":"enabled = true ∧ left = right"}

def trusted_smoke():
    # Author-controlled synthetic case, deliberately outside all 30 held-out
    # tasks. These are judge regression fixtures, not independent agent trials.
    t=PREFLIGHT_TASK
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


MAX_ADAPTER_BODY = 2 * 1024 * 1024

def adapter_submission(req, tasks):
    # Exact fixed input contract. No model-supplied commands or file paths.
    if not isinstance(req,dict) or set(req)!={"kind","task","arm","submission_sha256","files"}:
        raise ValueError("I1D_ADAPTER_ENVELOPE")
    if req["kind"]!="judge_submission" or req["arm"] not in ("proofscript","lean","conventional"):
        raise ValueError("I1D_ADAPTER_ARM")
    matches=[t for t in tasks if t["id"]==req["task"]]
    if len(matches)!=1:
        raise ValueError("I1D_ADAPTER_TASK")
    files=req["files"]
    expected={"solution.c"} if req["arm"]=="conventional" else {"Trial.lean","TrialProof.lean"}
    if not isinstance(files,dict) or set(files)!=expected:
        raise ValueError("I1D_ADAPTER_FILES")
    if not all(isinstance(v,str) and 0<len(v.encode("utf-8"))<=262144 for v in files.values()):
        raise ValueError("I1D_ADAPTER_SIZE")
    if digest(canonical(files))!=req["submission_sha256"]:
        raise ValueError("I1D_ADAPTER_SOURCE_HASH")
    return matches[0],files

def adapter_judge(req,tasks,review,revision,tool_versions):
    t,files=adapter_submission(req,tasks)
    start=time.monotonic()
    with tempfile.TemporaryDirectory(prefix="i1d-adapter-submission-") as td:
        folder=Path(td)
        for name,source in files.items():
            (folder/name).write_bytes(source.encode("utf-8"))
        # Keep stdout from proof/build/runtime tools out of the JSON transport.
        # Their diagnostics remain in the raw independent evidence, not in the
        # pass/fail feedback returned to the model by the coordinator.
        log=io.StringIO()
        with contextlib.redirect_stdout(log),contextlib.redirect_stderr(log):
            result=judge(t,req["arm"],folder)
    evidence={"revision":revision,"task_sha256":digest(TASKS.read_bytes()),
              "judge_sha256":digest(Path(__file__).read_bytes()),
              "tool_versions":tool_versions,"judge_seconds":time.monotonic()-start,
              "submission_sha256":req["submission_sha256"],"result":result,"log":log.getvalue()}
    return {"kind":"isolated_judge_result","task":req["task"],"arm":req["arm"],
            "submission_sha256":req["submission_sha256"],
            # This reference is an externally reviewed containment receipt,
            # not a proof or self-generated certificate of host isolation.
            "isolation_evidence":review,
            "judge_evidence":json.dumps(evidence,sort_keys=True,ensure_ascii=False,separators=(",",":")),
            **{k:result[k] for k in ("functional_pass","proof_pass","portability_pass",
                                   "source_bytes","proof_bytes","artifact_bytes")}}

def adapter_main(argv):
    p=argparse.ArgumentParser(description="Run inside an externally contained, reviewed judge environment")
    p.add_argument("--expected-revision",required=True)
    p.add_argument("--isolation-review",required=True,help="external containment and source-review receipt file")
    p.add_argument("--isolated-and-reviewed",action="store_true")
    p.add_argument("--preflight-fixture",action="store_true",help="accept only the S00 non-study smoke task")
    a=p.parse_args(argv)
    if not a.isolated_and_reviewed:
        p.error("external containment and review required; flag does not create a sandbox")
    if any(re.search(r"(^|_)(API_KEY|TOKEN|SECRET|PASSWORD|CREDENTIALS?)(_|$)",k,re.I)
           or k in ("SSH_AUTH_SOCK","AWS_ACCESS_KEY_ID","AWS_SESSION_TOKEN") for k in os.environ):
        p.error("credential-bearing judge environment")
    review_path=Path(a.isolation_review)
    if review_path.is_symlink() or not review_path.is_file() or not 0<review_path.stat().st_size<=65536:
        p.error("invalid external review receipt")
    review=review_path.read_text()
    if not review.strip():
        p.error("empty external review receipt")
    revision=git("rev-parse","HEAD").decode().strip()
    if revision!=a.expected_revision or not re.fullmatch(r"[0-9a-f]{40}",revision):
        p.error("judge revision mismatch")
    if git("status","--porcelain","--untracked-files=no").strip():
        p.error("dirty tracked judge revision")
    # Infrastructure failure is not a negative agent result. Check the
    # installed pinned toolchain and baseline module before running a trial.
    pin=(ROOT/"lean-toolchain").read_text().strip().split(":")[-1].removeprefix("v")
    tools={name:call([name,"--version"],ROOT).strip().splitlines()[0]
           for name in ("lean","gcc","node","git")}
    if f"version {pin}," not in tools["lean"]:
        p.error("unexpected Lean version")
    if not (ROOT/".lake/build/lib/lean/ProofScript/Admission.olean").is_file():
        p.error("judge baseline not built")
    raw=sys.stdin.buffer.read(MAX_ADAPTER_BODY+1)
    if len(raw)>MAX_ADAPTER_BODY:
        p.error("adapter input limit")
    req=json.loads(raw)
    row=adapter_judge(req,[PREFLIGHT_TASK] if a.preflight_fixture else load(),review,revision,tools)
    data=canonical(row)
    if len(data)>MAX_ADAPTER_BODY:
        p.error("judge evidence exceeds transport limit")
    sys.stdout.buffer.write(data)
    return 0

def adapter_self_test():
    # A trusted fixture not included in the held-out study. This executes
    # actual C only, no model and no trial records. Lean/ProofScript judge
    # paths remain covered by the separate trusted smoke.
    t={"id":"S01","args":["enabled","left","right"],"sig":"bww","ret":"b",
       "oracle":"enabled and left==right","spec":"enabled = true ∧ left = right"}
    files={"solution.c":"#include <stdint.h>\n_Bool solution(_Bool e,uint32_t l,uint32_t r){return e && l==r;}\n"}
    req={"kind":"judge_submission","task":"S01","arm":"conventional",
         "files":files,"submission_sha256":digest(canonical(files))}
    row=adapter_judge(req,[t],"OFFLINE FIXTURE ONLY; not containment evidence","fixture",{})
    assert row["functional_pass"] is True and row["proof_pass"] is None and row["portability_pass"] is None
    assert row["source_bytes"]==len(files["solution.c"].encode())
    bad_files={"solution.c":"#include <stdint.h>\n_Bool solution(_Bool e,uint32_t l,uint32_t r){return 0;}\n"}
    bad=adapter_judge({**req,"files":bad_files,"submission_sha256":digest(canonical(bad_files))},
                      [t],"OFFLINE FIXTURE ONLY","fixture",{})
    assert bad["functional_pass"] is False
    refusals=0
    for changed in ({"submission_sha256":"0"*64},{"task":"unknown"},
                    {"files":{"../escape.c":"int x;"}},{"arm":"lean"},{"command":"gcc"}):
        try: adapter_submission({**req,**changed},[t])
        except ValueError: refusals+=1
        else: raise AssertionError("accepted invalid judge envelope")
    print("I1D_JUDGE_ADAPTER_PASS 2 C fixtures;",refusals,"envelope refusals; no agent calls")
    return 0

def main():
    if sys.argv[1:]==["--adapter-self-test"]:
        return adapter_self_test()
    if sys.argv[1:2]==["--adapter"]:
        return adapter_main(sys.argv[2:])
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
