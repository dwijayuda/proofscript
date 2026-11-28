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
    names = ["reference", *report["identity"].keys()]
    if "framed_wasm_hex" in report:
        names.append("framed")
    for name in names:
        file=directory/(name+".wasm")
        module_checks += 1
        for case in report["cases"]:
            result = subprocess.run([str(exe),"inspect",str(file),str(case["x"]),str(case["y"])],
                                    text=True, capture_output=True)
            if case.get("trap"):
                assert result.returncode == 3 and "canonical Wasm trapped" in result.stderr
            else:
                assert result.returncode == 0 and int(result.stdout) == case["expected"], result.stderr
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
    bad_stack = pathlib.Path(tmp)/"bad-stack.wasm"
    # A syntactically recognized but invalid branch leaves three values.
    # Executing only the other arm would hide this validation bug.
    bad_stack.write_bytes(original.replace(then_arm, bytes.fromhex("047f200020002000")))
    assert subprocess.run([str(exe), "inspect", str(bad_stack), "2", "2"],
                          capture_output=True).returncode != 0
    trapping_file.write_bytes(traps)
    malformed_file.write_bytes(invalid)
    subprocess.run(["node", "-e", """
const assert = require('node:assert/strict');
const fs = require('node:fs');
const trapped = new WebAssembly.Module(fs.readFileSync(process.argv[1]));
const calc = new WebAssembly.Instance(trapped).exports.calc;
assert.equal(calc(2, 2), 0);
assert.throws(() => calc(1, 2), WebAssembly.RuntimeError);
for (const invalid of process.argv.slice(2)) {
  assert.throws(() => new WebAssembly.Module(fs.readFileSync(invalid)), WebAssembly.CompileError);
}
""", str(trapping_file), str(malformed_file), str(bad_stack)], check=True)
print("PASS: Wasm engine skipped an unreachable instruction in the unselected arm, "
      "trapped in the selected arm and rejected malformed block types and stack shapes")

# A legal but noncanonical Wasm length uses a padded ULEB encoding.
# The strict Lean decoder rejects it independently of execution.
with tempfile.TemporaryDirectory() as tmp:
    data = (root/"examples/generated/calc/reference.wasm").read_bytes()
    code_section_size_index = 32
    assert data[code_section_size_index-1] == 10 and data[code_section_size_index] < 128
    old_size = data[code_section_size_index]
    padded = data[:code_section_size_index] + bytes([old_size | 128, 0]) + data[code_section_size_index+1:]
    path = pathlib.Path(tmp)/"padded.wasm"
    path.write_bytes(padded)
    subprocess.run(["node", "-e",
        "const b=require('node:fs').readFileSync(process.argv[1]); new WebAssembly.Module(b);",
        str(path)], check=True)
    assert subprocess.run([str(exe), "inspect", str(path), "42", "7"],
                          capture_output=True).returncode != 0
print("PASS: strict decoder rejected a padded code-section length accepted by the Wasm engine")

# The scoped profile has its own checked call graph and local-index bounds.
with tempfile.TemporaryDirectory() as tmp:
    data = (root/"examples/generated/scoped-score/framed.wasm").read_bytes()
    call = data.index(b"\x10\x00")
    local_set = data.index(b"\x21\x02", call)
    mutations = [
        ("self-call", data[:call+1] + b"\x01" + data[call+2:], True),
        ("bad-local", data[:local_set+1] + b"\x7f" + data[local_set+2:], False),
    ]
    for name, contents, legal_wasm in mutations:
        path = pathlib.Path(tmp)/(name+".wasm")
        path.write_bytes(contents)
        assert subprocess.run([str(exe), "inspect", str(path), "42", "7"],
                              capture_output=True).returncode != 0
        subprocess.run(["node", "-e",
            "const b=require('node:fs').readFileSync(process.argv[1]);"
            "if(WebAssembly.validate(b)!==(process.argv[2]==='true'))process.exit(1)",
            str(path), str(legal_wasm).lower()], check=True)
print("PASS: framed decoder rejected self-calls and invalid local indices")

with tempfile.TemporaryDirectory() as tmp:
    original = (root/"examples/generated/checked-pair/reference.wasm").read_bytes()
    page = bytes.fromhex("050401010101")
    assert original.count(page) == 1
    altered = pathlib.Path(tmp)/"memory-limit.wasm"
    altered.write_bytes(original.replace(page, bytes.fromhex("050401010102")))
    failure = subprocess.run([str(exe), "inspect", str(altered), "0", "0"],
                             capture_output=True)
    assert failure.returncode != 0 and failure.returncode != 3
print("PASS: decoder rejected a noncanonical memory limit separately from a runtime trap")
