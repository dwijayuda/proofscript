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
REPS=3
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
    tasks=load()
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
    ledger={"task_sha256":digest(TASKS.read_bytes()),"script_sha256":digest(Path(__file__).read_bytes()),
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
        summary={"arm":arm,"expected":90,"recorded":len(rows),"functional_pass":sum(r["functional_pass"] is True for r in rows),
                 "proof_pass":None if arm=="conventional" else sum(r["proof_pass"] is True for r in rows),
                 "portability_pass":None if arm!="proofscript" else sum(r["portability_pass"] is True for r in rows),
                 "outcomes":{s:sum(r["status"]==s for r in rows) for s in ("completed","invalid","refused","timeout","error","blocked")}}
        for k in ("input_tokens","output_tokens","seconds","attempts","source_bytes","proof_bytes","artifact_bytes"):
            v=[r[k] for r in rows if r[k] is not None]
            summary[k]={"n":len(v),"median":statistics.median(v) if v else None,"total":sum(v) if v else None}
        repairs=[max(r["attempts"]-1,0) for r in rows]
        summary["repairs"]={"n":len(repairs),"median":statistics.median(repairs) if repairs else None,"total":sum(repairs)}
        print(json.dumps(summary,sort_keys=True))
    missing=sorted(set(required)-set(seen))
    print("I1D_AGENT_LEDGER",len(seen),"/",len(required),"records;",len(missing),"missing")
    # A ledger format check alone cannot establish real independent execution,
    # token telemetry authenticity, or isolation. Inspect underlying evidence.
    return 1 if missing else 0

def main():
    p=argparse.ArgumentParser(description=__doc__)
    s=p.add_subparsers(dest="mode",required=True)
    a=s.add_parser("prepare");a.add_argument("out",type=Path)
    a=s.add_parser("report");a.add_argument("records",type=Path)
    args=p.parse_args()
    if args.mode=="prepare":
        prepare(args.out)
        return 0
    if not args.records.is_dir():
        raise ValueError("records directory missing")
    return report(args.records)

if __name__=="__main__":
    sys.exit(main())
