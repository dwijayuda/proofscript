"""Finite JS probes against independent Python integer oracle. Not proof."""
import json
import pathlib
import random
import shutil
import subprocess

root = pathlib.Path(__file__).resolve().parents[1]
assert shutil.which("node"), "Node required for ES2025 conformance probes"
print(subprocess.check_output(["node", "--version"], text=True).strip(), flush=True)
print(subprocess.check_output(["node", "-p", "process.versions.v8"], text=True).strip(), flush=True)
edge = [0, 1, 2, 9, 10, 65535, 65536, 2**31-1, 2**31, 2**32-2, 2**32-1]
pairs = [(x,y) for x in edge for y in edge]
rng = random.Random(20261208)
pairs += [(rng.randrange(2**32),rng.randrange(2**32)) for _ in range(512)]
expected = [[x+y,x-y,(x+y)%2**32,(x-y)%2**32,x==y,x<y,x!=y,min(x,y),
             (2*(x+1))%2**32 if x<10 else (x-1)%2**32,None] for x,y in pairs]
for flags, mode in [([], "default"), (["--jitless"], "jitless")]:
    p = subprocess.run(["node",*flags,str(root/"tests/es2025/scalar_probe.mjs")],
                       input=json.dumps(pairs),text=True,stdout=subprocess.PIPE,check=True)
    actual = json.loads(p.stdout)
    assert actual == expected, f"ES2025 {mode} conformance mismatch"
    assert all(type(row[4]) is bool and type(row[5]) is bool and type(row[6]) is bool
               and row[9] is None and all(type(row[i]) is int for i in [0,1,2,3,7,8])
               for row in actual), "output type mismatch"
    print(f"ES2025_PROBE_PASS {mode} {len(pairs)} pairs",flush=True)
print("ES2025 finite conformance fixtures passed (not semantic proof).")
