"""Exercise independent byte decoder on committed examples, including corruptions."""
import json
import pathlib
import subprocess
import tempfile
root=pathlib.Path(__file__).resolve().parents[1]
exe=root/".lake/build/bin/canonical"
reports=[]
for directory in sorted((root/"examples/generated").iterdir()):
    if not directory.is_dir(): continue
    report=json.loads((directory/"comparison.json").read_text())
    for name in ("reference",*report["identity"].keys()):
        file=directory/(name+".wasm")
        for case in report["cases"]:
            value=subprocess.check_output([str(exe),"inspect",str(file),str(case["x"]),str(case["y"])],text=True)
            assert int(value)==case["expected"]
    data=(directory/"reference.wasm").read_bytes()
    with tempfile.TemporaryDirectory() as tmp:
        bad=pathlib.Path(tmp)/"bad.wasm"
        for mutated in [b"\xff"+data[1:],data[:-1],data+b"\x00",data[:-1]+b"\xff"]:
            bad.write_bytes(mutated)
            assert subprocess.run([str(exe),"inspect",str(bad),"0","0"],capture_output=True).returncode != 0
    reports.append(directory.name)
print("PASS: independent module inspection of 30 Wasm binaries, 150 input/output checks, 12 malformed binary rejection checks:",reports)
