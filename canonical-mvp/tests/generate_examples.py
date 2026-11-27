"""Regenerate snapshots using the actual Lean CLI, or check committed bytes.
No external compiler contributes to canonical Wasm; ordinary runtimes supply
separate empirical evidence. Run from any working directory.
"""
import argparse
import json
import pathlib
import random
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
EXE = ROOT / ".lake/build/bin/canonical"
TARGETS = [("lean","Calc.lean"),("rust","calc.rs"),("python","calc.py"),("js","calc.mjs"),("ts","calc.ts"),("php","calc.php"),("c","calc.c"),("go","calc.go"),("lua","calc.lua")]
BOUNDARY_CASES = [(0,0),(1,2),(42,7),(4294967295,10),(4294967295,4294967295)]
EXAMPLES = {
    "calc": lambda x,y: (2*x+y) % 2**32,
    "nested": lambda x,y: ((x+y)*(x+4294967295)) % 2**32,
    "literal": lambda x,y: 4294967295,
}

EXTENDED_EXAMPLES = {
    "unsigned-select": lambda x,y: (0 if x == 0 else y - 1) if x < y else (2*x) % 2**32,
    "boolean-result": lambda x,y: int(x < y or (x > y and 2147483647 < y)),
    "scoped-score": lambda x,y: (y + max(y,(3*x+y)%2**32)) % 2**32,
    "pair-search": lambda x,y: 1 if y == 42 else (0 if x == 42 else 2**32-1),
    "bounded-sum": lambda x,y: (x+y) % 2**32,
    "lean-scaled": lambda x,y: (17*x+y) % 2**32,
}


def run(*args):
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)

def extract_lean(out):
    out.mkdir()
    original = (ROOT/"examples"/"LeanScaled.lean").read_text()
    command = "#proofscript_extract scaled as extractedCorrect"
    proof = "\n#print axioms extractedCorrect\n#check extractedCorrect\n"
    (out/"Extraction.lean").write_text(original + "\n" + command + "\n" + proof)
    source = out/"source.ps"
    with tempfile.TemporaryDirectory() as tmp:
        driver = pathlib.Path(tmp)/"Extract.lean"
        driver.write_text(original + "\n" + command + " to " + json.dumps(str(source)) + "\n" + proof)
        evidence = subprocess.check_output(["lake", "env", "lean", str(driver)], cwd=ROOT)
    assert b"'extractedCorrect' depends on axioms: [propext]" in evidence
    (out/"extraction-proof.txt").write_bytes(evidence)
    return source


def generate(name, model, out):
    source = extract_lean(out) if name == "lean-scaled" else ROOT/"examples"/(name + ".ps")
    run(EXE, "build", source, out)
    cases = list(BOUNDARY_CASES)
    if name in EXTENDED_EXAMPLES:
        if source != out/"source.ps":
            (out/"source.ps").write_bytes(source.read_bytes())
        cases += [(0,1),(2,1),(1,1),(2**31-1,2**31),(2**32-1,2**31)]
        rng = random.Random(42)
        cases += [(rng.randrange(2**32),rng.randrange(2**32)) for _ in range(32)]
        if name == "pair-search":
            cases += [(42,0), (0,42), (42,42)]
    reference = (out/"reference.wasm").read_bytes()
    for target, filename in TARGETS:
        run(EXE, "verify", target, out/filename, source, out/(target+".wasm"))
        assert (out/(target+".wasm")).read_bytes() == reference
    expected = [model(x,y) for x,y in cases]
    report = {
        "example": name,
        "source": source.read_text().strip(),
        "wasm_bytes": len(reference),
        "wasm_hex": reference.hex(),
        "identity": {t: True for t,_ in TARGETS},
        "cases": [{"x":x,"y":y,"expected":v} for (x,y),v in zip(cases,expected)],
        "assurance": "canonical identity and modeled semantics; native runtimes and official Wasm semantics not formally certified",
    }
    (out/"comparison.json").write_text(json.dumps(report,indent=2)+"\n")
    # Test the actual generated source and Wasm for all three examples.
    run("lake","env","lean",out/"Calc.lean")
    if name in EXTENDED_EXAMPLES:
        # Lean evaluates the actual emitted definition against the same oracle.
        with tempfile.TemporaryDirectory() as tmp:
            checked = pathlib.Path(tmp)/"Checked.lean"
            checks = "\n".join(
                f"example : calculate {x} {y} = {v} := by decide"
                for (x,y),v in zip(cases,expected)
            )
            checked.write_text((out/"Calc.lean").read_text() + checks + "\n")
            run("lake","env","lean",checked)
    run("python3","-B","-c",
        "import sys; sys.path.insert(0,sys.argv[1]); import calc; assert [calc.calc(*p) for p in "+repr(cases)+"] == "+repr(expected),out)
    run("node","--input-type=module","-e",
        "import {readFileSync} from 'node:fs'; import {pathToFileURL} from 'node:url'; "
        "import assert from 'node:assert/strict'; "
        "const {calc}=await import(pathToFileURL(process.argv[1]+'/calc.mjs')); "
        "const {instance}=await WebAssembly.instantiate(readFileSync(process.argv[1]+'/reference.wasm')); "
        "const cases="+json.dumps(cases)+"; const expected="+json.dumps(expected)+";"
        "for(let i=0;i<cases.length;i++){assert.equal(calc(...cases[i]),expected[i]);"
        "assert.equal(instance.exports.calc(...cases[i])>>>0,expected[i]);}",out)
    with tempfile.TemporaryDirectory() as tmp:
        runner = pathlib.Path(tmp)/"runner.rs"
        runner.write_text('#[path = '+json.dumps(str(out/"calc.rs"))+'] mod calc;\nfn main(){\n' +
            '\n'.join(f'assert_eq!(calc::calc({x}u32,{y}u32),{v}u32);' for (x,y),v in zip(cases,expected))+'\n}\n')
        run("rustc","--edition=2021",runner,"-o",pathlib.Path(tmp)/"runner")
        run(pathlib.Path(tmp)/"runner")
        # Ordinary target-language toolchains are runtime tests ONLY.
        scratch=pathlib.Path(tmp)
        run("tsc","--strict","--target","ES2020","--module","commonjs","--outDir",scratch,out/"calc.ts")
        run("node","-e","const c=require(process.argv[1]).calc;const cases="+json.dumps(cases)+";const expected="+json.dumps(expected)+";for(let i=0;i<cases.length;i++)if(c(...cases[i])!==expected[i])process.exit(1)",scratch/"calc.js")
        run("php","-r","if(PHP_INT_SIZE!==8)exit(2);require $argv[1];"+
            "".join(f"if(calc({x},{y})!=={v})exit(1);" for (x,y),v in zip(cases,expected)),out/"calc.php")
        ctest=scratch/"runner.c"
        ctest.write_text('#include <stdint.h>\n#include <assert.h>\nuint32_t calc(uint32_t,uint32_t);\nint main(void){\n'+
            '\n'.join(f'assert(calc(UINT32_C({x}),UINT32_C({y}))==UINT32_C({v}));' for (x,y),v in zip(cases,expected))+'\nreturn 0;\n}\n')
        run("cc","-std=c11","-O2","-Wall","-Wextra",ctest,out/"calc.c","-o",scratch/"ctest")
        run(scratch/"ctest")
        # Go tests named source files in the same temporary directory.
        (scratch/"calc.go").write_bytes((out/"calc.go").read_bytes())
        gotest=scratch/"calc_test.go"
        gotest.write_text('package calc\nimport "testing"\nfunc TestCases(t *testing.T){\n'+
            '\n'.join(f'if Calc({x},{y}) != {v} {{ t.Fatal("mismatch") }}' for (x,y),v in zip(cases,expected))+'\n}\n')
        run("go","test",scratch/"calc.go",gotest)
        luatest=scratch/"runner.lua"
        luatest.write_text('assert(math.maxinteger == 9223372036854775807)\nlocal calc=dofile(arg[1])\n'+
            '\n'.join(f'assert(calc({x},{y}) == {v})' for (x,y),v in zip(cases,expected))+'\n')
        run("lua5.4",luatest,out/"calc.lua")
        # Independently mutate each new adapter's actual source body.
        for target,filename in TARGETS[4:]:
            original=(out/filename).read_text()
            bad=scratch/("bad-"+filename)
            bad.write_text(original+"\n")
            result=subprocess.run([str(EXE),"verify",target,str(bad),str(source),str(scratch/"bad.wasm")],capture_output=True)
            assert result.returncode != 0 and not (scratch/"bad.wasm").exists()


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--check",action="store_true")
    args=parser.parse_args()
    audit = subprocess.check_output(["lake", "env", "lean", "tests/Audit.lean"], cwd=ROOT)
    audit_path = ROOT/"examples"/"generated"/"AXIOMS.txt"
    if args.check:
        assert audit == audit_path.read_bytes(), "proof audit snapshot mismatch"
    else:
        audit_path.write_bytes(audit)
    for name, model in (EXAMPLES | EXTENDED_EXAMPLES).items():
        committed=ROOT/"examples"/"generated"/name
        with tempfile.TemporaryDirectory() as tmp:
            fresh=pathlib.Path(tmp)/name
            generate(name,model,fresh)
            files={p.name:p.read_bytes() for p in fresh.iterdir() if p.is_file()}
            if args.check:
                actual={p.name:p.read_bytes() for p in committed.iterdir() if p.is_file()}
                assert actual.keys()==files.keys(), (name,actual.keys(),files.keys())
                for filename,data in files.items():
                    assert actual[filename]==data, (name,filename,"snapshot mismatch")
            else:
                committed.mkdir(parents=True,exist_ok=True)
                for filename,data in files.items():
                    (committed/filename).write_bytes(data)
        print(f"PASS {name}: canonical source snapshots, nine identical candidate Wasm files, native Rust/Python/JS/TS/PHP/C/Go/Lua and Wasm examples")

if __name__=="__main__":
    main()
