"""Independent C11 probes vs mathematical integer oracle; finite testing only."""
import pathlib
import random
import subprocess
import tempfile
import shutil

root = pathlib.Path(__file__).resolve().parents[1]
edge = [0, 1, 2, 65535, 65536, 2**31-1, 2**31, 2**32-2, 2**32-1]
pairs = [(x,y) for x in edge for y in edge]
rng = random.Random(20261208)
pairs += [(rng.randrange(2**32),rng.randrange(2**32)) for _ in range(512)]
data = "".join(f"{x} {y}\n" for x,y in pairs)
expected = [
    ((x+y)%2**32, (x-y)%2**32, (x+y)%2**32, x+y, (x-y)%2**64,
     int(x==y),int(x<y),int(not x),int(bool(x)),x if x else 7,0)
    for x,y in pairs
]
with tempfile.TemporaryDirectory() as td:
    for compiler in ("gcc","clang"):
        assert shutil.which(compiler), f"Required conformance compiler missing: {compiler}"
        print(subprocess.check_output([compiler,"--version"],text=True).splitlines()[0],flush=True)
        for opt in ("-O0","-O2"):
            exe = pathlib.Path(td)/"probe"
            subprocess.run([compiler,"-std=c11","-pedantic-errors","-Wall","-Wextra","-Werror",
                            opt,"-fsanitize=undefined","-fno-sanitize-recover=all",
                            str(root/"tests/c11/scalar_probe.c"),"-o",str(exe)],check=True)
            p = subprocess.run([str(exe)],input=data,text=True,stdout=subprocess.PIPE,check=True)
            actual = [tuple(map(int,line.split())) for line in p.stdout.splitlines()]
            assert actual == expected, f"{compiler} {opt}: conformance mismatch"
            print(f"C11_PROBE_PASS {compiler} {opt} {len(pairs)} pairs",flush=True)
print("C11 finite conformance fixtures passed (not semantic proof).")
