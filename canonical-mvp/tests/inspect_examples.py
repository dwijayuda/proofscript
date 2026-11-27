"""Exercise independent byte decoder on committed examples, including corruptions."""
import json
import pathlib
import subprocess
import tempfile
root=pathlib.Path(__file__).resolve().parents[1]
exe=root/".lake/build/bin/canonical"
reports=[]
module_checks = executions = rejections = 0
for directory in sorted((root/"examples/generated").iterdir()):
    if not directory.is_dir(): continue
    report=json.loads((directory/"comparison.json").read_text())
    for name in ("reference",*report["identity"].keys()):
        file=directory/(name+".wasm")
        module_checks += 1
        for case in report["cases"]:
            value=subprocess.check_output([str(exe),"inspect",str(file),str(case["x"]),str(case["y"])],text=True)
            assert int(value)==case["expected"]
            executions += 1
    data=(directory/"reference.wasm").read_bytes()
    with tempfile.TemporaryDirectory() as tmp:
        bad=pathlib.Path(tmp)/"bad.wasm"
        mutations = [b"\xff"+data[1:],data[:-1],data+b"\x00",data[:-1]+b"\xff"]
        # Mutate the shape of a structured instruction without changing size.
        block = data.find(b"\x04\x7f")
        if block >= 0:
            mutations.append(data[:block+1] + b"\x40" + data[block+2:])
        for mutated in mutations:
            bad.write_bytes(mutated)
            assert subprocess.run([str(exe),"inspect",str(bad),"0","0"],capture_output=True).returncode != 0
            rejections += 1
    reports.append(directory.name)
print(f"PASS: independent module inspection of {module_checks} Wasm binaries, "
      f"{executions} input/output checks, {rejections} malformed binary rejections:", reports)

# Observe WebAssembly's real trap behavior independently of the Lean model.
with tempfile.TemporaryDirectory() as tmp:
    original = (root/"examples/generated/boolean-result/reference.wasm").read_bytes()
    then_arm = bytes.fromhex("047f418180808000")
    assert original.count(then_arm) == 1
    traps = original.replace(then_arm, bytes.fromhex("047f000101010101"))
    invalid = original.replace(then_arm, bytes.fromhex("04ff418180808000"))
    trapping_file = pathlib.Path(tmp)/"trap.wasm"
    malformed_file = pathlib.Path(tmp)/"invalid.wasm"
    trapping_file.write_bytes(traps)
    malformed_file.write_bytes(invalid)
    subprocess.run(["node", "-e", """
const assert = require('node:assert/strict');
const fs = require('node:fs');
const trapped = new WebAssembly.Module(fs.readFileSync(process.argv[1]));
const calc = new WebAssembly.Instance(trapped).exports.calc;
assert.equal(calc(2, 2), 0);
assert.throws(() => calc(1, 2), WebAssembly.RuntimeError);
assert.throws(() => new WebAssembly.Module(fs.readFileSync(process.argv[2])),
              WebAssembly.CompileError);
""", str(trapping_file), str(malformed_file)], check=True)
print("PASS: Wasm engine skipped an unreachable instruction in the unselected arm, "
      "trapped in the selected arm and rejected the invalid block type")
