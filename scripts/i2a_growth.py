"""End-to-end ordinary Lean growth gate. Never force legacy expansion.

Report separate producer/independent-replay times, artifact and receipt sizes.
Depth 50 is mandatory. Depth100 only deterministic budget refusals allowed.
Depth300 must refuse at admission or new preflight (no timeout-as-success).
"""
import json
from pathlib import Path
import tempfile
import time
import proofscript_i1c as old
import i2a_replay as ps

SOURCE="tests/i2a/Named.lean"
SCOPE="I2aNamed"
ALLOWED=("PS_NODE_LIMIT","PS_FUEL","PS_SHARED_BUDGET")
def maybe_emit(root,source,scope,name,required):
    start=time.monotonic()
    try:
        files=ps.execute_many(root,source,scope,[(name,None)],"emit")[name]
    except ValueError as e:
        if required or not any(x in str(e) for x in ALLOWED):
            raise
        print("I2A_NAMED_GROWTH_REFUSED",name,str(e),flush=True)
        return None, time.monotonic()-start
    return files,time.monotonic()-start

def main():
    rev=old.git("rev-parse","HEAD").decode().strip()
    evidence=old.ROOT/"i2a-growth-evidence"
    evidence.mkdir()
    bundles=evidence/"bundles"
    bundles.mkdir()
    rows=[]
    with old.workspace(rev) as producer:
        old.run(["lake","build","ProofScript.Shared.Pipeline"],producer)
        for family in ("double","branch"):
            for depth in (10,20,50,100):
                name=SCOPE+"."+family+str(depth)
                # Each declaration separately measures certificate construction,
                # including fresh replay; not an isolated compiler microbenchmark.
                files,seconds=maybe_emit(producer,SOURCE,SCOPE,name,depth<=50)
                row={"family":family,"depth":depth,"name":name,"producer_seconds":round(seconds,3)}
                if files is None:
                    row["status"]="DETERMINISTIC_REFUSAL"
                    rows.append(row)
                    continue
                src=old.validate(rev,SOURCE,SCOPE,name)
                files["manifest.json"]=ps.metadata(rev,SOURCE,SCOPE,name,src,files)
                old.write_bundle(bundles/(family+str(depth)),files)
                row["status"]="EMITTED"
                row["bytes"]={f:len(files[f]) for f in old.ARTIFACTS}
                row["receipt_bytes"]=len(files["receipt.txt"])
                # The frozen legacy guard is always invoked before old emission.
                # Never bypass its refusal or attempt to materialize exponential syntax.
                try:
                    legacy=old.execute(producer,SOURCE,SCOPE,name,"emit")
                except ValueError as e:
                    if "PS_ARTIFACT_BUDGET" not in str(e):
                        raise
                    row["legacy"]="PRE_FLIGHT_REFUSED"
                else:
                    row["legacy_bytes"]={f:len(legacy[f]) for f in old.ARTIFACTS}
                    row["legacy_over_shared"]={f:round(len(legacy[f])/len(files[f]),3) for f in old.ARTIFACTS}
                rows.append(row)
                print("I2A_NAMED_GROWTH_EMIT",json.dumps(row,sort_keys=True),flush=True)
        for family in ("double","branch"):
            name="I2aTooLarge."+family+"300"
            files,seconds=maybe_emit(producer,"tests/i2a/TooLarge.lean","I2aTooLarge",name,False)
            assert files is None,"depth300 unexpectedly accepted"
            rows.append({"family":family,"depth":300,"status":"DETERMINISTIC_REFUSAL","producer_seconds":round(seconds,3)})
    with old.workspace(rev) as verifier:
        old.run(["lake","build","ProofScript.Shared.Pipeline"],verifier)
        for row in rows:
            if row["status"]!="EMITTED":
                continue
            name=row["name"]
            files=old.read_files(bundles/(row["family"]+str(row["depth"])))
            src=old.validate(rev,SOURCE,SCOPE,name)
            assert files["manifest.json"]==ps.metadata(rev,SOURCE,SCOPE,name,src,files)
            start=time.monotonic()
            result=ps.execute_many(verifier,SOURCE,SCOPE,[(name,files)],"verify")[name]
            assert result["receipt.txt"]==files["receipt.txt"]
            row["replay_seconds"]=round(time.monotonic()-start,3)
            row["status"]="REPLAYED"
            print("I2A_NAMED_GROWTH_REPLAY",json.dumps(row,sort_keys=True),flush=True)
    (evidence/"report.json").write_text(json.dumps(rows,indent=2,sort_keys=True)+"\n")
    for family in ("double","branch"):
        required=[r for r in rows if r["family"]==family and r["depth"] in (10,20,50)]
        assert len(required)==3 and all(r["status"]=="REPLAYED" for r in required)
        for f in old.ARTIFACTS:
            assert required[0]["bytes"][f]<required[1]["bytes"][f]<required[2]["bytes"][f]
        # If both profiles safely emit at depth50 the roadmap requires
        # actual >=10x shrinkage. Otherwise report the old preflight refusal.
        target=required[-1]
        if "legacy_over_shared" in target:
            assert all(v>=10 for v in target["legacy_over_shared"].values()),target
        else:
            assert target["legacy"]=="PRE_FLIGHT_REFUSED"
    print("I2A_NAMED_GROWTH_PASS",flush=True)

if __name__=="__main__":
    main()
