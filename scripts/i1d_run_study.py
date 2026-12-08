"""I1d matched-study coordinator, using separately configured trusted adapters.

No default provider, credentials, network requests, or sandbox installation.
An explicit --execute flag is required. The adapter contract requires actual
provider invocation metadata and externally isolated judging. The coordinator
is not itself a security boundary. Never point judge_command at a host-local
uncontained judge. No generated or fixture outputs count as agent trials.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import tempfile
import time
import uuid

from i1d_agent_eval import (ROOT, TASKS, canonical, digest, plan, report,
                            MAX_ATTEMPTS, MAX_OUTPUT_TOKENS, MAX_SECONDS)
import i1d_agent_eval

MAX_RESPONSE = 2 * 1024 * 1024
MAX_FILE = 262144
ENV_KEYS = ("PATH","LANG","LC_ALL","SYSTEMROOT","WINDIR","TMP","TEMP","TMPDIR")
HEX = re.compile(r"[0-9a-f]{64}\Z")
GATES = ("functional_pass","proof_pass","portability_pass")
SIZES = ("source_bytes","proof_bytes","artifact_bytes")

class StudyError(RuntimeError):
    pass

def require(p, message):
    if not p:
        raise StudyError(message)

def exact_int(x):
    return type(x) is int

def nonempty(x):
    return isinstance(x,str) and bool(x.strip())

def sha(x):
    return isinstance(x,str) and HEX.fullmatch(x) is not None

def save(path, obj):
    raw=canonical(obj)
    # Exclusive create: never silently replace prior evidence or measurements.
    with path.open("xb") as f:
        f.write(raw)
    return digest(raw)

def read(path):
    require(path.is_file() and not path.is_symlink(),"missing or symlink evidence "+str(path))
    return json.loads(path.read_text())

def remaining(start):
    return MAX_SECONDS-(time.monotonic()-start)

def adapter(command, request, cwd, env, deadline):
    """Fixed, operator-configured argv, no shell or model-controlled commands."""
    require(deadline>0,"run budget exhausted")
    p=subprocess.Popen(command,cwd=cwd,env=env,stdin=subprocess.PIPE,
                       stdout=subprocess.PIPE,stderr=subprocess.PIPE,
                       start_new_session=(os.name=="posix"))
    try:
        out,err=p.communicate(canonical(request),timeout=deadline)
    except subprocess.TimeoutExpired:
        if os.name=="posix":
            os.killpg(p.pid,signal.SIGKILL)
        else:
            p.kill()
        p.communicate()
        raise StudyError("adapter deadline exceeded; retain interrupted run, do not fabricate telemetry")
    require(p.returncode==0,"adapter failed exit "+str(p.returncode))
    require(len(out)<=MAX_RESPONSE and len(err)<=MAX_RESPONSE,"adapter output limit")
    try:
        row=json.loads(out)
    except (UnicodeError,json.JSONDecodeError) as e:
        raise StudyError("adapter did not return a JSON object") from e
    require(isinstance(row,dict),"adapter did not return object")
    return row

def config(path):
    c=read(path)
    for key in ("model","model_revision","adapter_review","judge_isolation_review"):
        require(nonempty(c.get(key)),"missing config "+key)
    require(isinstance(c.get("settings"),dict),"settings must be a fixed object")
    require(c.get("authorized_actual_calls") is True,"actual-call authorization missing")
    for key in ("model_command","judge_command"):
        cmd=c.get(key)
        require(isinstance(cmd,list) and cmd and all(nonempty(s) for s in cmd),"invalid "+key)
        require(Path(cmd[0]).is_absolute() and Path(cmd[0]).is_file(),"adapter must be explicit absolute executable")
    keys=c.get("model_env",[])
    require(isinstance(keys,list) and all(nonempty(k) and k in os.environ for k in keys),"model env missing")
    require(not any(k in ("GITHUB_TOKEN","GH_TOKEN","SSH_AUTH_SOCK") for k in keys),"unrelated credential not allowed")
    return c

def environment(extra=()):
    return {k:os.environ[k] for k in set(ENV_KEYS)|set(extra) if k in os.environ}

def model_response(row,c,session,limit):
    require(row.get("kind")=="provider_response","not an actual provider-response envelope")
    require(row.get("session_id")==session,"model adapter session mismatch")
    require(row.get("model")==c["model"] and row.get("model_revision")==c["model_revision"],"model identity mismatch")
    require(row.get("settings")==c["settings"],"settings mismatch")
    require(nonempty(row.get("provider_request_id")),"missing provider request id")
    require(nonempty(row.get("provider_evidence")),"missing actual provider telemetry evidence")
    for key in ("input_tokens","output_tokens"):
        require(exact_int(row.get(key)) and row[key]>=0,"missing or invalid actual token count "+key)
    require(row["output_tokens"]<=limit,"provider exceeded remaining token budget")
    require(row.get("status") in ("completed","refused","invalid","error"),"unknown provider status")
    return row

def submission(row,arm):
    expected={"solution.c"} if arm=="conventional" else {"Trial.lean","TrialProof.lean"}
    files=row.get("files")
    require(isinstance(files,dict) and set(files)==expected,"incorrect submission file inventory")
    for f,raw in files.items():
        require(isinstance(raw,str) and 0<len(raw.encode())<=MAX_FILE,"invalid file "+f)
    return files

def judge_response(row,item,files):
    require(row.get("kind")=="isolated_judge_result","missing isolated judge envelope")
    require(row.get("task")==item["task"] and row.get("arm")==item["arm"],"judge task mismatch")
    require(row.get("submission_sha256")==digest(canonical(files)),"judge source mismatch")
    require(nonempty(row.get("isolation_evidence")) and nonempty(row.get("judge_evidence")),"judge evidence missing")
    arm=item["arm"]
    applicable={"functional_pass"}|({"proof_pass"} if arm!="conventional" else set())|({"portability_pass"} if arm=="proofscript" else set())
    for k in GATES:
        require(type(row.get(k)) is bool if k in applicable else row.get(k) is None,"invalid judge gate "+k)
    for k in ("source_bytes","proof_bytes","artifact_bytes"):
        require(row.get(k) is None or (exact_int(row[k]) and row[k]>=0),"invalid judge size "+k)
    source="solution.c" if arm=="conventional" else "Trial.lean"
    require(row["source_bytes"]==len(files[source].encode()),"source size mismatch")
    require(row["proof_bytes"]==(None if arm=="conventional" else len(files["TrialProof.lean"].encode())),"proof size mismatch")
    if arm!="proofscript":
        require(row["artifact_bytes"] is None,"unexpected artifact measurement")
    elif row["portability_pass"]:
        require(exact_int(row["artifact_bytes"]) and row["artifact_bytes"]>0,"missing actual artifact bytes")
    return row

def success(j):
    return j is not None and j["functional_pass"] is True and all(j[k] is not False for k in GATES)

def outcome(arm,last):
    result={}
    for k in GATES:
        applicable=k=="functional_pass" or (k=="proof_pass" and arm!="conventional") or (k=="portability_pass" and arm=="proofscript")
        result[k]=last[k] if last is not None else (False if applicable else None)
    for k in SIZES:
        result[k]=last[k] if last is not None else None
    return result

def assert_outcome(row,arm,status,last):
    require(row.get("status")==status,"record status differs from final attempt")
    for k,v in outcome(arm,last).items():
        require(type(row.get(k)) is type(v) and row.get(k)==v,"record differs from judge: "+k)

def one(item,c,out,seen_requests):
    rid=item["id"]
    folder=out/"evidence"/rid
    require(not folder.exists(),"interrupted or existing run "+rid+"; review evidence before any retry")
    folder.mkdir()
    session=str(uuid.uuid4())
    start=time.monotonic()
    transcript={"id":rid,"session_id":session,"attempts":[]}
    judges=[]
    total_in=total_out=0
    last=None
    status="invalid"
    feedback=[]
    # Record the run start before an invocation. An interrupted run is visible,
    # not an invitation to silently re-run or choose the best result.
    save(folder/"start.json",{"id":rid,"session_id":session,"packet_sha256":digest(canonical(item))})
    try:
        with tempfile.TemporaryDirectory(prefix="i1d-agent-") as agentdir, tempfile.TemporaryDirectory(prefix="i1d-judge-") as judgedir:
            for n in range(1,MAX_ATTEMPTS+1):
                limit=MAX_OUTPUT_TOKENS-total_out
                if limit<=0 or remaining(start)<=0:
                    # No new submission was made; retain final judged outcome.
                    break
                request={"kind":"fresh_task" if n==1 else "same_run_repair",
                         "session_id":session,"attempt":n,"prompt":item["prompt"],
                         "prior_attempts":feedback,"model":c["model"],"model_revision":c["model_revision"],
                         "settings":c["settings"],"max_output_tokens":limit,
                         "response_contract":{"files":["solution.c"] if item["arm"]=="conventional" else ["Trial.lean","TrialProof.lean"]}}
                save(folder/f"request-{n}.json",request)
                raw=adapter(c["model_command"],request,agentdir,environment(c.get("model_env",[])),remaining(start))
                save(folder/f"provider-{n}.json",raw)
                response=model_response(raw,c,session,limit)
                pid=response["provider_request_id"]
                require(pid not in seen_requests,"duplicate provider invocation id")
                seen_requests.add(pid)
                total_in+=response["input_tokens"];total_out+=response["output_tokens"]
                transcript["attempts"].append({"request":request,"response":response})
                last=None
                if response["status"]!="completed":
                    status=response["status"]
                    break
                try:
                    files=submission(response,item["arm"])
                except StudyError:
                    feedback=feedback+[{"attempt":n,"feedback":"Return exactly the requested source files."}]
                    status="invalid"
                    continue
                payload={"kind":"judge_submission","task":item["task"],"arm":item["arm"],
                         "submission_sha256":digest(canonical(files)),"files":files}
                # Never send hidden vectors, expected outputs or raw compiler/
                # judge diagnostics back to the model. Only the pass/fail gates.
                save(folder/f"submission-{n}.json",payload)
                raw=adapter(c["judge_command"],payload,judgedir,environment(),remaining(start))
                save(folder/f"judge-{n}.json",raw)
                last=judge_response(raw,item,files)
                judges.append(last)
                status="completed"
                if success(last):
                    break
                feedback=feedback+[{"attempt":n,"files":files,"feedback":{k:last[k] for k in GATES}}]
    except (StudyError,OSError,subprocess.SubprocessError) as e:
        # Infrastructure fault (including missing telemetry) cannot become a
        # complete actual-agent record. Preserve raw evidence and stop.
        save(folder/"interrupted.json",{"error":str(e),"observed_attempts":len(transcript["attempts"])})
        raise
    seconds=time.monotonic()-start
    if seconds>MAX_SECONDS:
        save(folder/"interrupted.json",{"error":"wall-clock budget exceeded","seconds":seconds})
        raise StudyError("run exceeded budget; review interrupted evidence")
    require(transcript["attempts"],"no actual provider response")
    row={"id":rid,"task_sha256":digest(TASKS.read_bytes()),
         "protocol_sha256":digest(Path(i1d_agent_eval.__file__).read_bytes()),
         "kind":"actual_agent_run","model":c["model"],"model_revision":c["model_revision"],
         "settings":c["settings"],"session_id":session,"status":status,
         "attempts":len(transcript["attempts"]),"seconds":seconds,
         "input_tokens":total_in,"output_tokens":total_out}
    row.update(outcome(item["arm"],last))
    row["transcript_sha256"]=save(folder/"transcript.json",transcript)
    row["judge_evidence_sha256"]=save(folder/"judge-evidence.json",{"id":rid,"judgments":judges})
    save(out/"records"/(rid+".json"),row)
    print("I1D_ACTUAL_RECORD",rid,status,row["attempts"],row["input_tokens"],row["output_tokens"],flush=True)
    return row

def audit(out,c):
    _,items=plan()
    ids={x["id"]:x for x in items}
    seen=set()
    for path in sorted((out/"records").glob("*.json")):
        row=read(path);rid=row["id"]
        require(rid in ids and path.name==rid+".json","unknown or mismatched record")
        item=ids[rid]
        folder=out/"evidence"/rid
        require(not (folder/"interrupted.json").exists(),"interrupted record")
        tr=read(folder/"transcript.json")
        je=read(folder/"judge-evidence.json")
        require(sha(row.get("transcript_sha256")) and digest((folder/"transcript.json").read_bytes())==row["transcript_sha256"],"transcript hash mismatch")
        require(digest((folder/"judge-evidence.json").read_bytes())==row["judge_evidence_sha256"],"judge hash mismatch")
        require(tr["id"]==je["id"]==rid and tr["session_id"]==row["session_id"],"evidence identity")
        require(0<len(tr["attempts"])==row["attempts"]<=MAX_ATTEMPTS,"attempt mismatch")
        start=read(folder/"start.json")
        require(start=={"id":rid,"session_id":row["session_id"],"packet_sha256":digest(canonical(item))},"run-start binding")
        ni=no=0
        observed_judges=[]
        feedback=[]
        last=None
        status="invalid"
        expected_files={"start.json","transcript.json","judge-evidence.json"}
        for n,attempt in enumerate(tr["attempts"],1):
            req=attempt["request"];response=attempt["response"]
            expected_files.update({f"request-{n}.json",f"provider-{n}.json"})
            require(req==read(folder/f"request-{n}.json") and response==read(folder/f"provider-{n}.json"),"raw evidence mismatch")
            expected_request={"kind":"fresh_task" if n==1 else "same_run_repair",
                "session_id":row["session_id"],"attempt":n,"prompt":item["prompt"],
                "prior_attempts":feedback,"model":c["model"],"model_revision":c["model_revision"],
                "settings":c["settings"],"max_output_tokens":MAX_OUTPUT_TOKENS-no,
                "response_contract":{"files":["solution.c"] if item["arm"]=="conventional" else ["Trial.lean","TrialProof.lean"]}}
            require(req==expected_request,"request mismatch or feedback leakage")
            response=model_response(response,c,row["session_id"],MAX_OUTPUT_TOKENS-no)
            require(response["provider_request_id"] not in seen,"provider request replay")
            seen.add(response["provider_request_id"]);ni+=response["input_tokens"];no+=response["output_tokens"]
            last=None
            if response["status"]!="completed":
                status=response["status"]
                require(n==row["attempts"],"attempt after terminal response")
                continue
            try:
                files=submission(response,item["arm"])
            except StudyError:
                status="invalid"
                feedback=feedback+[{"attempt":n,"feedback":"Return exactly the requested source files."}]
                continue
            payload={"kind":"judge_submission","task":item["task"],"arm":item["arm"],
                     "submission_sha256":digest(canonical(files)),"files":files}
            require(read(folder/f"submission-{n}.json")==payload,"submission evidence mismatch")
            expected_files.update({f"submission-{n}.json",f"judge-{n}.json"})
            last=judge_response(read(folder/f"judge-{n}.json"),item,files)
            observed_judges.append(last)
            status="completed"
            if success(last):
                require(n==row["attempts"],"attempt after successful judgment")
            else:
                feedback=feedback+[{"attempt":n,"files":files,"feedback":{k:last[k] for k in GATES}}]
        require({p.name for p in folder.iterdir()}==expected_files,"extra or missing attempt evidence")
        require(ni==row["input_tokens"] and no==row["output_tokens"],"token totals mismatch")
        require(je["judgments"]==observed_judges,"judge evidence mismatch")
        assert_outcome(row,item["arm"],status,last)
        require(row["model"]==c["model"] and row["model_revision"]==c["model_revision"] and row["settings"]==c["settings"],"record settings mismatch")
    return seen

def self_test():
    # Schema checks only. Never create actual-agent records from fixtures.
    c={"model":"fixture","model_revision":"fixture","settings":{}}
    base={"kind":"provider_response","session_id":"test","model":"fixture","model_revision":"fixture",
          "settings":{},"provider_request_id":"test-only","provider_evidence":"schema fixture",
          "input_tokens":1,"output_tokens":2,"status":"completed","files":{"solution.c":"int x;"}}
    model_response(base,c,"test",2)
    submission(base,"conventional")
    count=0
    for change in ({"output_tokens":3},{"output_tokens":True},{"session_id":"wrong"},{"provider_request_id":""},{"model_revision":"wrong"},{"provider_evidence":""}):
        try: model_response({**base,**change},c,"test",2)
        except StudyError: count+=1
        else: raise AssertionError("accepted invalid adapter telemetry")
    try: submission({**base,"files":{"../x":"bad"}},"conventional")
    except StudyError: count+=1
    else: raise AssertionError("accepted path")
    # A changed summary cannot replace an unsuccessful independent judgment.
    judge={"functional_pass":True,"proof_pass":False,"portability_pass":False,
           "source_bytes":32,"proof_bytes":16,"artifact_bytes":None}
    row={"status":"completed",**outcome("proofscript",judge)}
    assert_outcome(row,"proofscript","completed",judge)
    for changed in ({"proof_pass":True},{"portability_pass":True},{"functional_pass":1},
                    {"source_bytes":0},{"status":"invalid"}):
        try: assert_outcome({**row,**changed},"proofscript","completed",judge)
        except StudyError: count+=1
        else: raise AssertionError("accepted changed measurement outcome")
    print("I1D_COORDINATOR_SCHEMA_PASS",count,"refusals; no model calls or agent records")

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--self-test",action="store_true")
    p.add_argument("--config",type=Path)
    p.add_argument("--out",type=Path)
    p.add_argument("--execute",action="store_true",help="explicitly authorize actual calls using reviewed config")
    p.add_argument("--audit-only",action="store_true")
    p.add_argument("--limit",type=int,help="pause after this many additional records; reduced gate still 54")
    a=p.parse_args()
    if a.self_test:
        self_test()
        return 0
    if not a.config or not a.out:
        p.error("config and output directory required")
    if a.execute==a.audit_only:
        p.error("choose exactly one of --execute or --audit-only")
    if a.limit is not None and a.limit<1:
        p.error("positive limit required")
    c=config(a.config)
    out=a.out.resolve()
    # Persist configuration identity without any credential values.
    binding={"config_sha256":digest(canonical(c)),
             "task_sha256":digest(TASKS.read_bytes()),
             "protocol_sha256":digest(Path(i1d_agent_eval.__file__).read_bytes()),
             "coordinator_sha256":digest(Path(__file__).read_bytes())}
    if not out.exists():
        require(a.execute,"audit directory missing")
        out.mkdir();(out/"records").mkdir();(out/"evidence").mkdir()
        save(out/"binding.json",binding)
    require(read(out/"binding.json")==binding,"study configuration or frozen protocol changed")
    seen=audit(out,c)
    if a.audit_only:
        return report(out/"records")
    _,items=plan()
    done=0
    for item in items:
        if (out/"records"/(item["id"]+".json")).exists(): continue
        if a.limit is not None and done>=a.limit: break
        one(item,c,out,seen);done+=1
    audit(out,c)
    return report(out/"records")

if __name__=="__main__":
    try:
        sys.exit(main())
    except StudyError as e:
        print("I1D_STUDY_BLOCKED",str(e),file=sys.stderr)
        sys.exit(2)
