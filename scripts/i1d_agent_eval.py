"""Frozen held-out task packets and complete-run ledger for I1d.

This trusted orchestration tool does not execute arbitrary model output.
An independently configured model runner and isolated judge produce result
records. No synthetic run is accepted as agent measurement. The owner must
supply real isolated execution and telemetry, not just a transcript summary.
"""
import argparse
import ast
import hashlib
import itertools
import json
from pathlib import Path
import random
import statistics
import sys

ROOT=Path(__file__).resolve().parents[1]
TASKS=ROOT/"experiments/i1d/tasks.json"
ARMS=("proofscript","lean","conventional")
# Owner-authorized reduced exploratory protocol, frozen before measurement.
# Full original 30-task bank remains unchanged; only the planned subset changes.
STUDY_ID="i1d-reduced-exploratory-v1"
SELECTED_TASK_IDS=["P03","P06","P10","I02","I04","I10","E02","E06","E09"]
REPS=2
MAX_ATTEMPTS=3
MAX_OUTPUT_TOKENS=12000
MAX_SECONDS=900
M=0xffffffff
EDGES=[0,1,2,3,4,5,9,10,11,0x7fffffff,0x80000000,M-1,M]
# Expressions are reviewer-authored, pinned data, not agent-provided programs.
ALLOWED=(ast.Expression,ast.BoolOp,ast.UnaryOp,ast.BinOp,ast.Compare,ast.IfExp,
    ast.Name,ast.Load,ast.Constant,ast.Tuple,ast.Call,ast.And,ast.Or,ast.Not,
    ast.Add,ast.Sub,ast.Eq,ast.NotEq,ast.Lt,ast.LtE,ast.Gt,ast.GtE,ast.In)

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def canonical(x):
    return (json.dumps(x,sort_keys=True,separators=(",",":"),ensure_ascii=True)+"\n").encode()

def load():
    tasks=json.loads(TASKS.read_text())
    assert len(tasks)==30 and len({t["id"] for t in tasks})==30
    assert {t["id"] for t in tasks}=={f"{f}{i:02}" for f in "PIE" for i in range(1,11)}
    for t in tasks:
        assert len(t["args"])==len(t["sig"]) and t["ret"] in ("w","b")
        tree=ast.parse(t["oracle"],mode="eval")
        for n in ast.walk(tree):
            assert isinstance(n,ALLOWED),n
            if isinstance(n,ast.Name):
                assert n.id in {*t["args"],"min","max"}
            if isinstance(n,ast.Call):
                assert isinstance(n.func,ast.Name) and n.func.id in ("min","max") and not n.keywords
    return tasks

def vectors(t):
    rng=random.Random(0x1d2026+sum(map(ord,t["id"])))
    # Exhaustive cross product of boundary values for 2 or 3 word fields,
    # all Boolean assignments, plus seeded random pairs/triples and relations.
    words=t["sig"].count("w")
    pairs=list(itertools.product(EDGES,repeat=words))
    pairs += [tuple(rng.getrandbits(32) for _ in range(words)) for _ in range(512)]
    for _ in range(256):
        x=rng.getrandbits(32)
        y=max(0,min(M,x+rng.choice([-1,0,1])))
        pairs.append((x,y) if words==2 else (x,y,rng.choice([0,1,x,y,M])))
    rows=[]
    code=compile(ast.parse(t["oracle"],mode="eval"),"<frozen-oracle>","eval")
    for bs in itertools.product((False,True),repeat=t["sig"].count("b")):
        for ws in pairs:
            b,w=iter(bs),iter(ws)
            args=[next(b) if a=="b" else next(w) for a in t["sig"]]
            want=eval(code,{"__builtins__":{},"min":min,"max":max},dict(zip(t["args"],args)))
            assert (type(want) is bool if t["ret"]=="b" else type(want) is int and 0<=want<=M)
            rows.append([args,want])
    return rows

def statement(t):
    binder=" ".join(f"({n} : {'Bool' if k=='b' else 'BitVec 32'})" for n,k in zip(t["args"],t["sig"]))
    call="Trial.solution "+" ".join(t["args"])
    target=f"{call} = true ↔ ({t['spec']})" if t["ret"]=="b" else f"({call}).toNat = ({t['spec']})"
    return binder,target

def prompt(t,arm):
    names=", ".join(f"{n}: {'Boolean' if k=='b' else 'unsigned 32-bit word'}" for n,k in zip(t["args"],t["sig"]))
    family={"P":"a=authenticated, b=blocked, admin=administrator, x=actor ID, y=resource owner ID",
            "I":"s=current stock, c=capacity, q=requested quantity",
            "E":"m=active member, b=blocked, d=category, q=requested quantity, k=remaining quota"}
    common=f"Task {t['id']}: {t['description']}.\nInputs in exact order: {names}. {family[t['id'][0]]}.\n"
    common+="All word quantities are mathematical unsigned counts; do not rely on overflow. Return the requested Boolean decision or unsigned count. No external dependencies. No changing the task or tests.\n"
    if t["id"].startswith("I"):
        common+="Valid stock means current stock is at most capacity. If the stated update conditions are not met, return the original stock, unless the task explicitly specifies a different fallback.\n"
    else:
        common+="Return true exactly when the stated conditions hold, and false otherwise.\n"
    if arm=="conventional":
        args=", ".join(f"{'_Bool' if k=='b' else 'uint32_t'} {n}" for n,k in zip(t["args"],t["sig"]))
        ret="_Bool" if t["ret"]=="b" else "uint32_t"
        return common+f"Return one C11 source file with #include <stdint.h> and function {ret} solution({args}); test evidence only, no proof required."
    bind,goal=statement(t)
    ret="Bool" if t["ret"]=="b" else "BitVec 32"
    extra=("The executable declaration must fit PS-Scalar-0.1: ordinary Lean definition, literal Bool/BitVec 32 types, immutable let, if Boolean then else, !, add/sub, decide word equality, decide (x.toNat < y.toNat), in-namespace acyclic scalar helpers. No unsupported operations, recursion, custom instances, unsafe/extern/implemented_by. Proof-only code may use full Lean. The independent judge will export and replay C11/JS/Wasm using the pinned I1c CLI; do not claim to have executed tools you did not run."
           if arm=="proofscript" else "Use ordinary Lean 4.36.0 and its standard library. No ProofScript tools. Full Lean allowed for executable definition and proof.")
    return common+f"Return two files: Trial.lean defining Trial.solution {bind} : {ret}; TrialProof.lean importing Trial and proving theorem Trial.correct {bind} : {goal}. No sorry/admit or new axioms. {extra}"

def plan():
    bank={t["id"]:t for t in load()}
    assert len(SELECTED_TASK_IDS)==9 and len(set(SELECTED_TASK_IDS))==9
    assert all(sum(i.startswith(f) for i in SELECTED_TASK_IDS)==3 for f in "PIE")
    tasks=[bank[i] for i in SELECTED_TASK_IDS]
    items=[]
    # Rotate arms across task/repetition; each independent invocation starts fresh.
    for i,t in enumerate(tasks):
        for rep in range(1,REPS+1):
            k=(i+rep-1)%len(ARMS)
            for arm in ARMS[k:]+ARMS[:k]:
                items.append({"id":f"{t['id']}-{rep}-{arm}","task":t["id"],"repetition":rep,"arm":arm,
                              "prompt":prompt(t,arm),"budget":{"attempts":MAX_ATTEMPTS,"output_tokens":MAX_OUTPUT_TOKENS,"seconds":MAX_SECONDS}})
    return tasks,items

def prepare(out):
    tasks,items=plan()
    out.mkdir()
    public=out/"agent-packets"
    private=out/"judge-only"
    public.mkdir();private.mkdir()
    for t in tasks:
        bind,goal=statement(t)
        rows=vectors(t)
        (private/(t["id"]+".json")).write_bytes(canonical({"task":t,"vectors":rows,"required_theorem":f"theorem Trial.correct {bind} : {goal}"}))
        print("I1D_TASK",t["id"],len(rows),"oracle cases")
    for item in items:
        (public/(item["id"]+".json")).write_bytes(canonical(item))
    # Judge material must not enter agent contexts. Git revision and hashes
    # identify the frozen inputs; they do not prove isolation.
    ledger={"study_id":STUDY_ID,"selected_task_ids":SELECTED_TASK_IDS,
            "task_sha256":digest(TASKS.read_bytes()),"script_sha256":digest(Path(__file__).read_bytes()),
            "arms":ARMS,"repetitions":REPS,"runs":[{k:v for k,v in x.items() if k!="prompt"} for x in items],
            "judge_sha256":{p.name:digest(p.read_bytes()) for p in private.iterdir()}}
    (out/"plan.json").write_bytes(canonical(ledger))
    print("I1D_AGENT_PLAN",len(tasks),"tasks",len(items),"packets; no agent runs executed")

def report(records):
    _,items=plan()
    required={x["id"]:x for x in items}
    seen={}
    for path in sorted(records.glob("*.json")):
        row=json.loads(path.read_text())
        rid=row["id"]
        assert rid in required and rid not in seen,(rid,"duplicate or unknown")
        assert row["task_sha256"]==digest(TASKS.read_bytes())
        assert row["protocol_sha256"]==digest(Path(__file__).read_bytes())
        assert row["kind"]=="actual_agent_run" and row["model"] and row["model_revision"]
        assert row["session_id"] and row["transcript_sha256"] and row["judge_evidence_sha256"]
        assert row["status"] in ("completed","invalid","refused","timeout","error","blocked")
        assert type(row["attempts"]) is int and 0<=row["attempts"]<=MAX_ATTEMPTS
        assert type(row["seconds"]) in (int,float) and 0<=row["seconds"]<=MAX_SECONDS
        for key in ("input_tokens","output_tokens"):
            assert row[key] is None or (type(row[key]) is int and row[key]>=0),key
        assert row["output_tokens"] is None or row["output_tokens"]<=MAX_OUTPUT_TOKENS
        for key in ("functional_pass","proof_pass","portability_pass"):
            assert row[key] is None or type(row[key]) is bool
        for key in ("source_bytes","proof_bytes","artifact_bytes"):
            assert row[key] is None or (type(row[key]) is int and row[key]>=0),key
        arm=required[rid]["arm"]
        if arm=="conventional":
            assert row["proof_pass"] is None and row["portability_pass"] is None
        if arm=="lean":
            assert row["portability_pass"] is None
        if row["status"]!="completed":
            assert row["functional_pass"] is not True and row["proof_pass"] is not True and row["portability_pass"] is not True
        seen[rid]=row
    if seen:
        assert len({(r["model"],r["model_revision"],json.dumps(r["settings"],sort_keys=True)) for r in seen.values()})==1,"unmatched model/settings"
        assert len({r["session_id"] for r in seen.values()})==len(seen),"session reuse"
    for arm in ARMS:
        rows=[r for id,r in seen.items() if required[id]["arm"]==arm]
        summary={"arm":arm,"expected":sum(x["arm"]==arm for x in items),"recorded":len(rows),"functional_pass":sum(r["functional_pass"] is True for r in rows),
                 "proof_pass":None if arm=="conventional" else sum(r["proof_pass"] is True for r in rows),
                 "portability_pass":None if arm!="proofscript" else sum(r["portability_pass"] is True for r in rows),
                 "outcomes":{s:sum(r["status"]==s for r in rows) for s in ("completed","invalid","refused","timeout","error","blocked")}}
        for k in ("input_tokens","output_tokens","seconds","attempts","source_bytes","proof_bytes","artifact_bytes"):
            v=[r[k] for r in rows if r[k] is not None]
            summary[k]={"n":len(v),"median":statistics.median(v) if v else None,"total":sum(v) if v else None}
        repairs=[max(r["attempts"]-1,0) for r in rows]
        summary["repairs"]={"n":len(repairs),"median":statistics.median(repairs) if repairs else None,"total":sum(repairs)}
        print(json.dumps(summary,sort_keys=True))
    # Matched descriptive analysis. Repetitions are nested within task, not
    # independent task samples. Retain missing pairs and all negative outcomes.
    # Compare common functional gate across arms; proofs only across formal arms.
    groups={(x["task"],x["repetition"]):{} for x in items}
    for rid,row in seen.items():
        x=required[rid]
        groups[(x["task"],x["repetition"])][x["arm"]]=row
    for task in SELECTED_TASK_IDS:
        for arm in ARMS:
            rows=[g[arm] for (t,_),g in groups.items() if t==task and arm in g]
            print("I1D_TASK_SUMMARY",json.dumps({"task":task,"arm":arm,"expected":REPS,
                  "recorded":len(rows),"functional_pass":sum(r["functional_pass"] is True for r in rows),
                  "proof_pass":None if arm=="conventional" else sum(r["proof_pass"] is True for r in rows),
                  "portability_pass":None if arm!="proofscript" else sum(r["portability_pass"] is True for r in rows)},sort_keys=True))
    for a,b in itertools.combinations(ARMS,2):
        for family in ("all","P","I","E"):
            planned=[(k,g) for k,g in groups.items() if family=="all" or k[0].startswith(family)]
            pairs=[(k,g[a],g[b]) for k,g in planned if a in g and b in g]
            summary={"arms":[a,b],"family":family,"expected_pairs":len(planned),"recorded_pairs":len(pairs)}
            for gate in ("functional_pass","proof_pass"):
                if gate=="proof_pass" and "conventional" in (a,b):
                    continue
                scored=[(x[gate] is True,y[gate] is True) for _,x,y in pairs]
                summary[gate]={"both_pass":sum(x and y for x,y in scored),
                               "a_only":sum(x and not y for x,y in scored),
                               "b_only":sum(y and not x for x,y in scored),
                               "neither":sum(not x and not y for x,y in scored)}
            for metric in ("input_tokens","output_tokens","seconds","attempts","source_bytes","proof_bytes"):
                vals=[(k,x[metric]-y[metric]) for k,x,y in pairs if x[metric] is not None and y[metric] is not None]
                by_task={t:[v for (tid,_),v in vals if tid==t] for t in SELECTED_TASK_IDS}
                task_means=[statistics.mean(v) for v in by_task.values() if v]
                summary[metric+"_a_minus_b"]={"pairs":len(vals),"tasks":len(task_means),
                    "median_pair_difference":statistics.median(v for _,v in vals) if vals else None,
                    "mean_task_difference":statistics.mean(task_means) if task_means else None,
                    "task_means":{t:statistics.mean(v) for t,v in by_task.items() if v}}
            print("I1D_PAIRED_SUMMARY",json.dumps(summary,sort_keys=True))
    missing=sorted(set(required)-set(seen))
    print("I1D_AGENT_LEDGER",len(seen),"/",len(required),"records;",len(missing),"missing")
    # A ledger format check alone cannot establish real independent execution,
    # token telemetry authenticity, or isolation. Inspect underlying evidence.
    return 1 if missing else 0

def self_test():
    tasks,items=plan()
    assert [t["id"] for t in tasks]==SELECTED_TASK_IDS
    assert len(load())==30 and len(tasks)==9 and len(items)==54
    assert len({x["id"] for x in items})==54
    assert all(sum(x["arm"]==a for x in items)==18 for a in ARMS)
    for f in "PIE":
        local=[x for x in items if x["task"].startswith(f)]
        assert len(local)==18
        for a in ARMS:
            assert sum(x["arm"]==a for x in local)==6
            assert all(sum(local[j]["arm"]==a for j in range(pos,len(local),3))==2 for pos in range(3))
    for t in tasks:
        for rep in range(1,REPS+1):
            block=[x for x in items if x["task"]==t["id"] and x["repetition"]==rep]
            assert set(x["arm"] for x in block)==set(ARMS)
            assert all(x["budget"]=={"attempts":3,"output_tokens":12000,"seconds":900} for x in block)
        rows=vectors(t)
        outputs=[w for _,w in rows]
        if t["ret"]=="b":
            assert set(outputs)=={True,False}
        else:
            assert any(a[0]!=w for a,w in rows) and any(a[0]==w for a,w in rows)
    print("I1D_REDUCED_PLAN_PASS 9 tasks 54 trials 18 per arm; balanced family/position; nonvacuous oracles; no agent records")
    return 0

def main():
    p=argparse.ArgumentParser(description=__doc__)
    s=p.add_subparsers(dest="mode",required=True)
    s.add_parser("self-test")
    a=s.add_parser("prepare");a.add_argument("out",type=Path)
    a=s.add_parser("report");a.add_argument("records",type=Path)
    args=p.parse_args()
    if args.mode=="self-test":
        return self_test()
    if args.mode=="prepare":
        prepare(args.out)
        return 0
    if not args.records.is_dir():
        raise ValueError("records directory missing")
    return report(args.records)

if __name__=="__main__":
    sys.exit(main())
