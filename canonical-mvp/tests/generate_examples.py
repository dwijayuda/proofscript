"""Regenerate snapshots using the actual Lean CLI, or check committed bytes.
No external compiler contributes to canonical Wasm; ordinary runtimes supply
separate empirical evidence. Run from any working directory.
"""
import argparse
import json
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
EXE = ROOT / ".lake/build/bin/canonical"
TARGETS = [("lean","Calc.lean"),("rust","calc.rs"),("python","calc.py"),("js","calc.mjs")]
CASES = [(0,0),(1,2),(42,7),(4294967295,10),(4294967295,4294967295)]
EXAMPLES = {
    "calc": lambda x,y: (2*x+y) % 2**32,
    "nested": lambda x,y: ((x+y)*(x+4294967295)) % 2**32,
    "literal": lambda x,y: 4294967295,
}

def run(*args):
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)

def generate(name, model, out):
    source = ROOT / "examples" / (name + ".ps")
    run(EXE, "build", source, out)
    reference = (out/"reference.wasm").read_bytes()
    for target, filename in TARGETS:
        run(EXE, "verify", target, out/filename, source, out/(target+".wasm"))
        assert (out/(target+".wasm")).read_bytes() == reference
    expected = [model(x,y) for x,y in CASES]
    report = {
        "example": name,
        "source": source.read_text().strip(),
        "wasm_bytes": len(reference),
        "wasm_hex": reference.hex(),
        "identity": {t: True for t,_ in TARGETS},
        "cases": [{"x":x,"y":y,"expected":v} for (x,y),v in zip(CASES,expected)],
        "assurance": "canonical identity and modeled semantics; native runtimes and official Wasm semantics not formally certified",
    }
    (out/"comparison.json").write_text(json.dumps(report,indent=2)+"\n")
    # Test the actual generated source and Wasm for all three examples.
    run("lake","env","lean",out/"Calc.lean")
    run("python3","-B","-c",
        "import sys; sys.path.insert(0,sys.argv[1]); import calc; assert [calc.calc(*p) for p in "+repr(CASES)+"] == "+repr(expected),out)
    run("node","--input-type=module","-e",
        "import {readFileSync} from 'node:fs'; import {pathToFileURL} from 'node:url'; "
        "import assert from 'node:assert/strict'; "
        "const {calc}=await import(pathToFileURL(process.argv[1]+'/calc.mjs')); "
        "const {instance}=await WebAssembly.instantiate(readFileSync(process.argv[1]+'/reference.wasm')); "
        "const cases="+json.dumps(CASES)+"; const expected="+json.dumps(expected)+";"
        "for(let i=0;i<cases.length;i++){assert.equal(calc(...cases[i]),expected[i]);"
        "assert.equal(instance.exports.calc(...cases[i])>>>0,expected[i]);}",out)
    with tempfile.TemporaryDirectory() as tmp:
        runner = pathlib.Path(tmp)/"runner.rs"
        runner.write_text('#[path = '+json.dumps(str(out/"calc.rs"))+'] mod calc;\nfn main(){\n' +
            '\n'.join(f'assert_eq!(calc::calc({x}u32,{y}u32),{v}u32);' for (x,y),v in zip(CASES,expected))+'\n}\n')
        run("rustc","--edition=2021",runner,"-o",pathlib.Path(tmp)/"runner")
        run(pathlib.Path(tmp)/"runner")

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--check",action="store_true")
    args=parser.parse_args()
    for name, model in EXAMPLES.items():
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
        print(f"PASS {name}: canonical source snapshots, four identical Wasm files, native Python/JS/Rust and Wasm examples")

if __name__=="__main__":
    main()
