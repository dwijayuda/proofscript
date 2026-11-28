"""Executable evidence, not a formal semantic correspondence proof."""
import importlib.util
import json
import pathlib
import random
import subprocess
import tempfile

root = pathlib.Path(__file__).resolve().parents[1]
ref = root / "examples/calc.ps"

def run(*args, **kw):
    return subprocess.run(args, cwd=root, check=True, text=True, **kw)

with tempfile.TemporaryDirectory() as tmp:
    out = pathlib.Path(tmp)
    exe = root / ".lake/build/bin/canonical"
    run(str(exe), "build", str(ref), str(out))
    reference = (out / "reference.wasm").read_bytes()
    for target, filename in [("lean","Calc.lean"),("rust","calc.rs"),("python","calc.py"),("js","calc.mjs")]:
        candidate = out / (target + ".wasm")
        run(str(exe), "verify", target, str(out/filename), str(ref), str(candidate))
        assert candidate.read_bytes() == reference
    # Check generated Lean source with the real Lean elaborator.
    run("lake", "env", "lean", str(out/"Calc.lean"))
    # Mutations: changed expression, altered helper, suffix, malformed syntax.
    original = (out/"calc.py").read_text()
    for text in [original.replace("lit(2)", "lit(3)"),
                 original.replace("a+b", "a-b"),
                 original + "# extra\n", original.replace("lit(2)", "lit(4294967296)")]:
        bad = out/"bad.py"
        bad.write_text(text)
        witness = out/"bad.wasm"
        result = subprocess.run([str(exe),"verify","python",str(bad),str(ref),str(witness)],cwd=root)
        assert result.returncode != 0 and not witness.exists()
    # Syntax can parse while the type checker still refuses the expression.
    for body in [
        "add(0,y)", "ltw(1,x)", "ite(x,x,y)", "ite(1,x,0)",
        "ite(1,x)", "ite(1,x,ite(0,0,lit(4294967296)))",
    ]:
        ill_typed = out / "invalid.ps"
        ill_typed.write_text(f"def calc(x,y) = {body}\n")
        dest = out / "invalid"
        result = subprocess.run([str(exe), "build", str(ill_typed), str(dest)], cwd=root)
        assert result.returncode != 0 and not dest.exists()
    reference_source = root / "examples/unsigned-select.ps"
    branch_out = out / "branch"
    run(str(exe), "build", str(reference_source), str(branch_out))
    # Alter the actual control expression, leaving its helper/header intact.
    native = branch_out / "calc.mjs"
    original = native.read_text()
    for edited in [original.replace("!= 0 ?", "== 0 ?"),
                   original.replace("ltw(x,y)", "eqw(x,y)")]:
        assert edited != original
        native.write_text(edited)
        result = subprocess.run([str(exe), "verify", "js", str(native),
                                 str(reference_source), str(out/"mutated.wasm")], cwd=root)
        assert result.returncode != 0 and not (out/"mutated.wasm").exists()
    # Reject escape from a lexical scope and prefixes of the call graph
    # that refer to an as-yet undefined function, even when unused.
    for source_text in [
        "def calc(x,y) = var(0)\n",
        "def calc(x,y) = let(x,var(1))\n",
        "def calc(x,y) = let(var(0),x)\n",
        "def calc(x,y) = let(add(1,x),x)\n",
        "def f0(x,y) = call(0,x,y)\ndef calc(x,y) = x\n",
        "def f0(x,y) = call(1,x,y)\ndef f1(x,y) = x\ndef calc(x,y) = x\n",
        "def f1(x,y) = x\ndef calc(x,y) = x\n",
        "def f0(x,y) = x\ndef calc(x,y) = call(0,1,y)\n",
        "def f0(x,y) = x\ndef calc(x,y) = call(0,x)\n",
        "def f0(x,y) = x\ndef calc(x,y) = call(0,x,y,1)\n",
        "def calc(x,y) = repeat(17,x,var(0))\n",
        "def calc(x,y) = repeat(0,x,var(2))\n",
        "def calc(x,y) = repeat(1,x,1)\n",
        "def calc(x,y) = pairAt(1,x,y,x)\n",
        "def calc(x,y) = pairAt(lit(0),x,y,0)\n",
    ]:
        invalid = out/"invalid-scope.ps"
        invalid.write_text(source_text)
        result = subprocess.run([str(exe), "build", str(invalid), str(out/"invalid")], cwd=root)
        assert result.returncode != 0 and not (out/"invalid").exists()
    for count in (0, 16):
        loop_source = out/"bounded.ps"
        loop_source.write_text(f"def calc(x,y) = repeat({count},x,add(var(0),lit(1)))\n")
        dest = out/f"bounded-{count}"
        run(str(exe), "build", str(loop_source), str(dest))
        value = run(str(exe), "inspect", str(dest/"reference.wasm"), str(2**32-1), "0",
                    capture_output=True)
        assert int(value.stdout) == (2**32-1+count) % 2**32
    # Each rejected kernel term must fail before writing a ProofScript artifact.
    for decls, error in [
        ("opaque f : UInt32 → UInt32 → UInt32 := fun x y => x",
         "requires a transparent definition"),
        ("opaque hidden : UInt32 := 9\ndef f (x y : UInt32) := x + hidden",
         "unsupported Lean kernel term"),
        ("axiom hidden : UInt32\ndef f (x y : UInt32) := x + hidden",
         "unapproved axiom dependencies"),
        ("noncomputable def f (x y : UInt32) := x + y",
         "requires a computable definition"),
        ("def f (x y : UInt32) := x - y",
         "unsupported Lean operation"),
        ("def f (x y : UInt32) : UInt32 := 4294967296",
         "literal outside the range"),
        ("def f (x y : Nat) : Nat := x",
         "expected UInt32"),
        ("def f (x y : UInt32) : UInt32 := by sorry",
         "unapproved axiom dependencies"),
    ]:
        program = out/"Reject.lean"
        result_path = out/"reject.ps"
        program.write_text("import Canonical.Extract\n" + decls +
                           "\n#proofscript_extract f as rejected to " +
                           json.dumps(str(result_path)) + "\n")
        result = subprocess.run(["lake", "env", "lean", str(program)], cwd=root,
                                text=True, capture_output=True)
        assert result.returncode != 0 and error in result.stdout and not result_path.exists(), result.stdout
    for body in ["pairGet(1,x,y)", "pairGet(x,1,y)", "pairGet(x,var(0),y)"]:
        invalid = out/"ill-typed-memory.ps"
        invalid.write_text(f"def calc(x,y) = {body}\n")
        binary = out/"ill-typed-memory.wasm"
        failure = subprocess.run([str(exe), "build-framed", str(invalid), str(binary)],
                                 cwd=root, capture_output=True)
        assert failure.returncode != 0 and not binary.exists()
    spec = importlib.util.spec_from_file_location("calc", out/"calc.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    rng = random.Random(42)
    cases = [(0,0),(4294967295,10),(4294967295,4294967295)]
    cases += [(rng.randrange(2**32),rng.randrange(2**32)) for _ in range(128)]
    expected = [(2*x+y)%2**32 for x,y in cases]
    assert [module.calc(x,y) for x,y in cases] == expected
    # Execute actual JS and actual Wasm binary in Node.
    (out/"check.mjs").write_text("""
import {calc} from './calc.mjs';
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const {instance} = await WebAssembly.instantiate(readFileSync(new URL('./reference.wasm',import.meta.url)));
const cases = """+json.dumps(cases)+""";
const expected = """+json.dumps(expected)+""";
for (let i=0;i<cases.length;i++) {
  assert.equal(calc(...cases[i]), expected[i]);
  assert.equal(instance.exports.calc(...cases[i]) >>> 0, expected[i]);
}
""")
    run("node", str(out/"check.mjs"))
    # Compile generated Rust as ordinary Rust and execute the same cases.
    (out/"runner.rs").write_text('mod calc;\nfn main() {\n' +
        '\n'.join(f'assert_eq!(calc::calc({x}u32,{y}u32),{v}u32);' for (x,y),v in zip(cases,expected)) + '\n}\n')
    run("rustc", "--edition=2021", str(out/"runner.rs"), "-o", str(out/"runner"))
    run(str(out/"runner"))
    # Literal signed LEB boundary: all bits set.
    edge = out/"edge.ps"
    edge.write_text("def calc(x,y) = lit(4294967295)\n")
    edgeout = out/"edge"
    run(str(exe),"build",str(edge),str(edgeout))
    run("node","-e","const fs=require('fs'); WebAssembly.instantiate(fs.readFileSync(process.argv[1])).then(({instance})=>{if((instance.exports.calc(0,0)>>>0)!==4294967295)process.exit(1)})",str(edgeout/"reference.wasm"))
    print("PASS: four reconstructions, byte identity, negative source/type/scope/loop/extraction checks, native Python/JS/Rust and Wasm (131 inputs), high-bit literal")
