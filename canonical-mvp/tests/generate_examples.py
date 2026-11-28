"""Regenerate snapshots using the actual Lean CLI, or check committed bytes.
No external compiler contributes to canonical Wasm; ordinary runtimes supply
separate empirical evidence. Run from any working directory.
"""
import argparse
import hashlib
import json
import pathlib
import random
import re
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
    "optimized-calc": lambda x,y: (x+y) % 2**32,
    "packed-sort": lambda x,y: (min(x,y)+65536*max(x,y)) % 2**32,
    "budget-approval": lambda x,y: int(0 < x <= y),
    "word-product": lambda x,y: x*y % 2**32,
}


ALGORITHM_PROOFS = {
    "packed-sort": """
-- The low 16 bits hold the smaller input, the high 16 bits the larger.
theorem packed_sorted_pair (x y : Nat) (hx : x < 65536) (hy : y < 65536) :
    calculate x y = min x y + 65536 * max x y := by
  by_cases h : x < y
  · have hxy : x ≤ y := Nat.le_of_lt h
    have hm : y * 65536 < 4294967296 := by omega
    have ha : x + y * 65536 < 4294967296 := by omega
    simp [calculate, ltw, h, add, mul, lit, Nat.mod_eq_of_lt hm,
      Nat.mod_eq_of_lt ha, Nat.min_eq_left hxy, Nat.max_eq_right hxy] <;> omega
  · have hyx : y ≤ x := by omega
    have hm : x * 65536 < 4294967296 := by omega
    have ha : y + x * 65536 < 4294967296 := by omega
    simp [calculate, ltw, h, add, mul, lit, Nat.mod_eq_of_lt hm,
      Nat.mod_eq_of_lt ha, Nat.min_eq_right hyx, Nat.max_eq_left hyx] <;> omega

#print axioms packed_sorted_pair
""",
    "budget-approval": """
-- x is a requested amount and y is the available budget, both unsigned.
theorem approves_positive_affordable_request (x y : Nat) :
    calculate x y = (if 0 < x ∧ x ≤ y then 1 else 0) := by
  by_cases hx : x = 0
  · simp [calculate, eqw, ltw, lit, hx]
  · by_cases h : y < x
    · have h' : ¬(0 < x ∧ x ≤ y) := by omega
      simp [calculate, eqw, ltw, lit, hx, h, h']
    · have h' : 0 < x ∧ x ≤ y := by omega
      simp [calculate, eqw, ltw, lit, hx, h, h']

#print axioms approves_positive_affordable_request
""",
}


def run(*args):
    subprocess.run([str(a) for a in args], cwd=ROOT, check=True)

def extract_lean(out):
    out.mkdir()
    original = "import Canonical.Certified\n\n" + (ROOT/"examples"/"LeanScaled.lean").read_text()
    command = "#proofscript_extract scaled as extractedCorrect"
    proof = """
def extractedIR : Canonical.Expr := .add (.mul .x (.lit 17)) .y

theorem checkedExecution (x y : UInt32) :
    Canonical.WasmSpec.ExecutesBytes (Canonical.wasmBytes extractedIR)
      x.toBitVec y.toBitVec (scaled x y).toBitVec :=
  Canonical.WasmSpec.extracted_definition_executes scaled extractedIR
    extractedCorrect x y (by simp [extractedIR, Canonical.validLiterals, Canonical.modulus])
    (by simp [extractedIR, Canonical.functionBody, Canonical.compile, Canonical.encodeCode,
      Canonical.encodeInstr, Canonical.sleb32, Canonical.modulus])
    (by simp [extractedIR, Canonical.codePayload, Canonical.functionBody, Canonical.compile,
      Canonical.encodeCode, Canonical.encodeInstr, Canonical.sleb32, Canonical.modulus,
      Canonical.unsigned, Canonical.uleb])

#print axioms extractedCorrect
#check extractedCorrect
#print axioms checkedExecution
#check checkedExecution
"""
    direct = '#proofscript_wasm scaled as directExecution to '
    direct_audit = "\n#print axioms directExecution\n#check directExecution\n"
    (out/"Extraction.lean").write_text(
        original + "\n" + command + "\n" + proof + direct + '"direct.wasm"' + direct_audit)
    source = out/"source.ps"
    with tempfile.TemporaryDirectory() as tmp:
        driver = pathlib.Path(tmp)/"Extract.lean"
        driver.write_text(
            original + "\n" + command + " to " + json.dumps(str(source)) + "\n" + proof +
            direct + json.dumps(str(out/"direct.wasm")) + direct_audit)
        result = subprocess.run(["lake", "env", "lean", str(driver)], cwd=ROOT,
                                stdout=subprocess.PIPE)
        if result.returncode:
            print(result.stdout.decode())
            result.check_returncode()
        evidence = result.stdout
    assert b"'extractedCorrect' depends on axioms: [propext]" in evidence
    (out/"extraction-proof.txt").write_bytes(evidence)
    return source


def check_attestation(out, profile, source, reference_wasm):
    candidate = out/"calc.mjs"
    candidate_wasm = out/"js.wasm"
    manifest = out/(profile + "-attestation.json")
    inputs = [profile, "js", source, candidate, reference_wasm, candidate_wasm, ROOT]
    run(EXE, "attest", *inputs, manifest)
    run(EXE, "check-attestation", *inputs, manifest)
    data = json.loads(manifest.read_bytes())
    assert data["validation"]["irIdentity"] == (profile != "performance")
    assert bool(data["proofDependencies"]) == (profile != "compatible")
    assert data["artifacts"] == {
        field: hashlib.sha256(path.read_bytes()).hexdigest()
        for field, path in zip(
            ["referenceSourceSha256", "candidateSourceSha256", "referenceWasmSha256", "candidateWasmSha256"],
            [source, candidate, reference_wasm, candidate_wasm],
        )
    }
    assert all(hashlib.sha256((ROOT/file).read_bytes()).hexdigest() == digest
               for file, digest in data["specificationFiles"].items())
    with tempfile.TemporaryDirectory() as tmp:
        scratch = pathlib.Path(tmp)

        def reject(args, path):
            result = subprocess.run([str(EXE), "check-attestation", *map(str,args), str(path)],
                                    cwd=ROOT, capture_output=True)
            assert result.returncode != 0

        forged = scratch/"forged.json"
        forged.write_text(json.dumps({**data, "assurance": "certified"}))
        reject(inputs, forged)
        if data["proofDependencies"]:
            forged.write_text(json.dumps({**data, "proofDependencies": {}}))
            reject(inputs, forged)
        modified_source = scratch/"modified.mjs"
        modified_source.write_bytes(candidate.read_bytes() + b"\n")
        different_source = list(inputs)
        different_source[3] = modified_source
        reject(different_source, manifest)
        modified_binary = scratch/"modified.wasm"
        modified_binary.write_bytes(candidate_wasm.read_bytes() + b"\x00")
        different_binary = list(inputs)
        different_binary[5] = modified_binary
        reject(different_binary, manifest)
        wrong_profile = list(inputs)
        wrong_profile[0] = "certified"
        reject(wrong_profile, manifest)


def check_word_primitives(source, out, scratch):
    # Ordinary Number multiplication rounds; the integer-only PHP path
    # promotes to float when invoked without signed32 operands.
    run("node", "--input-type=module", "-e",
        "import {pathToFileURL} from 'node:url';"
        "const {calc}=await import(pathToFileURL(process.argv[1]));"
        "const top=4294967295;"
        "if(calc(top,top)!==1||(top*top>>>0)!==0)process.exit(1)",
        out/"calc.mjs")
    run("php", "-r",
        "require $argv[1];$top=4294967295;"
        "if(calc($top,$top)!==1||!is_float($top*$top))exit(1);",
        out/"calc.php")
    for target, filename, original, replacement in [
        ("js", "calc.mjs", "Math.imul(a,b)", "(a*b)"),
        ("php", "calc.php", "signed32($a)*signed32($b)", "$a*$b"),
    ]:
        text = (out/filename).read_text()
        assert original in text
        mutated = scratch/("tampered-" + filename)
        mutated.write_text(text.replace(original, replacement))
        dest = scratch/"tampered-word.wasm"
        failure = subprocess.run([str(EXE), "verify", target, str(mutated), str(source), str(dest)],
                                 cwd=ROOT, capture_output=True)
        assert failure.returncode != 0 and not dest.exists()


def generate(name, model, out):
    source = extract_lean(out) if name == "lean-scaled" else ROOT/"examples"/(name + ".ps")
    if name == "optimized-calc":
        run(EXE, "build-performance", source, out)
        with tempfile.TemporaryDirectory() as tmp:
            run(EXE, "build", source, tmp)
            unoptimized = pathlib.Path(tmp)/"reference.wasm"
            (out/"unoptimized.wasm").write_bytes(unoptimized.read_bytes())
        verifier_source = out/"normalized.ps"
    else:
        run(EXE, "build", source, out)
        verifier_source = source
    cases = list(BOUNDARY_CASES)
    if name in EXTENDED_EXAMPLES:
        if source != out/"source.ps":
            (out/"source.ps").write_bytes(source.read_bytes())
        cases += [(0,1),(2,1),(1,1),(2**31-1,2**31),(2**32-1,2**31)]
        rng = random.Random(42)
        cases += [(rng.randrange(2**32),rng.randrange(2**32)) for _ in range(32)]
        if name == "pair-search":
            cases += [(42,0), (0,42), (42,42)]
        elif name == "packed-sort":
            cases += [(65535,0), (0,65535), (65535,65535), (23,4), (4,23)]
        elif name == "budget-approval":
            cases += [(0,42), (42,0), (42,42), (43,42)]
    reference = (out/"reference.wasm").read_bytes()
    if name == "lean-scaled":
        assert (out/"direct.wasm").read_bytes() == reference
    for target, filename in TARGETS:
        run(EXE, "verify", target, out/filename, verifier_source, out/(target+".wasm"))
        assert (out/(target+".wasm")).read_bytes() == reference
    if name == "optimized-calc":
        unoptimized = out/"unoptimized.wasm"
        assert unoptimized.read_bytes() != reference
        check_attestation(out, "performance", source, unoptimized)
    elif name == "unsigned-select":
        for profile in ("model", "compatible"):
            check_attestation(out, profile, source, out/"reference.wasm")
    if name in ("scoped-score", "pair-search", "bounded-sum"):
        framed = out/"framed.wasm"
        run(EXE, "build-framed", source, framed)
        assert framed.read_bytes() != reference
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
    if name == "optimized-calc":
        report["unoptimized_wasm_hex"] = unoptimized.read_bytes().hex()
        report["deviations"] = "neutral operation elision changes machine code; see performance attestation"
        run("node", "-e",
            "const b=require('node:fs').readFileSync(process.argv[1]);"
            "const calc=new WebAssembly.Instance(new WebAssembly.Module(b)).exports.calc;"
            "const cases="+json.dumps(cases)+"; const expected="+json.dumps(expected)+";"
            "for(let i=0;i<cases.length;i++)if((calc(...cases[i])>>>0)!==expected[i])process.exit(1)",
            unoptimized)
    if name in ("scoped-score", "pair-search", "bounded-sum"):
        report["framed_wasm_hex"] = framed.read_bytes().hex()
        report["framed_model"] = "two-word function example with lexical locals and earlier-only calls"
        run("node", "-e",
            "const b=require('node:fs').readFileSync(process.argv[1]);"
            "const calc=new WebAssembly.Instance(new WebAssembly.Module(b)).exports.calc;"
            "const cases="+json.dumps(cases)+"; const expected="+json.dumps(expected)+";"
            "for(let i=0;i<cases.length;i++)if((calc(...cases[i])>>>0)!==expected[i])process.exit(1)",
            framed)
    (out/"comparison.json").write_text(json.dumps(report,indent=2)+"\n")
    # Test the actual generated source and Wasm for all three examples.
    run("lake","env","lean",out/"Calc.lean")
    if name in ALGORITHM_PROOFS:
        proof = out/"Proof.lean"
        proof.write_text((out/"Calc.lean").read_text() + ALGORITHM_PROOFS[name])
        run("lake","env","lean",proof)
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
        if name == "word-product":
            check_word_primitives(source, out, scratch)
        # Independently mutate each new adapter's actual source body.
        for target,filename in TARGETS[4:]:
            original=(out/filename).read_text()
            bad=scratch/("bad-"+filename)
            bad.write_text(original+"\n")
            result=subprocess.run([str(EXE),"verify",target,str(bad),str(verifier_source),str(scratch/"bad.wasm")],capture_output=True)
            assert result.returncode != 0 and not (scratch/"bad.wasm").exists()


def generate_checked_pair(out):
    out.mkdir()
    source = ROOT/"examples"/"checked-pair.ps"
    (out/"source.ps").write_bytes(source.read_bytes())
    artifact = out/"reference.wasm"
    run(EXE, "build-framed", source, artifact)
    n = 2**32
    cases = [{"x":x, "y":y, "expected": ((y+1) if x == 0 else 2*y) % n}
             for x,y in [(0,0),(1,0),(0,n-1),(1,n-1),(1,65535),(0,42)]]
    cases += [{"x":x, "y":42, "trap":True} for x in (2,3,65536,n-1)]
    run("node", "-e", """
const fs = require('node:fs');
const assert = require('node:assert/strict');
const module = new WebAssembly.Module(fs.readFileSync(process.argv[1]));
assert.deepEqual(WebAssembly.Module.exports(module), [{name:'calc',kind:'function'}]);
const calc = new WebAssembly.Instance(module).exports.calc;
for (const c of JSON.parse(process.argv[2])) {
  if (c.trap) assert.throws(() => calc(c.x,c.y), WebAssembly.RuntimeError);
  else assert.equal(calc(c.x,c.y)>>>0, c.expected);
}
""", artifact, json.dumps(cases))
    report = {
        "example": "checked-pair",
        "source": source.read_text().strip(),
        "wasm_hex": artifact.read_bytes().hex(),
        "wasm_bytes": artifact.stat().st_size,
        "identity": {},
        "cases": cases,
        "assurance": "framed ProofScript only, private little-endian i32 cells at 0 and 4",
    }
    (out/"comparison.json").write_text(json.dumps(report,indent=2)+"\n")


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--check",action="store_true")
    args=parser.parse_args()
    for path in [ROOT/"Canonical.lean", ROOT/"Main.lean", *sorted((ROOT/"Canonical").glob("*.lean"))]:
        assert not re.search(r"\b(?:sorry|admit)\b|^\s*(?:(?:private|protected)\s+)?axiom\s+",
                             path.read_text(), re.MULTILINE), (path, "unapproved proof escape")
    audit = subprocess.check_output(["lake", "env", "lean", "tests/Audit.lean"], cwd=ROOT)
    audit_path = ROOT/"examples"/"generated"/"AXIOMS.txt"
    if args.check:
        assert audit == audit_path.read_bytes(), "proof audit snapshot mismatch"
    else:
        audit_path.write_bytes(audit)
    for name, model in (EXAMPLES | EXTENDED_EXAMPLES | {"checked-pair": None}).items():
        committed=ROOT/"examples"/"generated"/name
        with tempfile.TemporaryDirectory() as tmp:
            fresh=pathlib.Path(tmp)/name
            if model is None:
                generate_checked_pair(fresh)
            else:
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
        if model is None:
            print(f"PASS {name}: framed module, in-range word results and out-of-bounds Wasm traps")
        else:
            print(f"PASS {name}: canonical source snapshots, nine identical candidate Wasm files, native Rust/Python/JS/TS/PHP/C/Go/Lua and Wasm examples")

if __name__=="__main__":
    main()
