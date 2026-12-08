"""Independent replay reads observed artifact and manifest bytes. It never calls
the emission executable and never imports proof source supplied by the bundle.
Kernel reduction checks the literal observed bytes against reviewed definitions.
The Python file-to-literal adapter, trusted review checkout and Git object DB
are explicit trust boundaries, not a verified filesystem or Git implementation."""
import pathlib, subprocess, tempfile, sys, re
ROOT=pathlib.Path(__file__).resolve().parents[1]
BASE="9f5967e956d186d39732c4e97c53f59f6d078ca3"
FIXTURES=("inc","update","below","allowed","unit","nested")
TARGETS=("c","js","wasm")
PATHS=tuple("ProofScript/Theory/"+name+".lean" for name in
    ("Foundation","Translation","Example","Core","C11","ES2025","Wasm1","Certified"))+("lean-toolchain","lakefile.toml")
def git(*args):
    return subprocess.check_output(["git",*args],cwd=ROOT)
def verify_closure(closure_root):
    for p in PATHS:
        actual=(closure_root/p).read_bytes()
        expected=git("show",BASE+":"+p)
        if actual!=expected:
            raise ValueError("closure mismatch: "+p)
    return True
REVIEW_PATHS=("ProofScript/Theory/Artifact.lean","ProofScript.lean","scripts/replay_t7.py",
    "scripts/check_t7.py","tests/t7/Emit.lean","tests/t7/runtime.c","tests/t7/runtime.mjs")
def revision_record():
    head=git("rev-parse","HEAD").decode().strip()
    lines=["ProofScript T7 reviewed revision v1","revision="+head]
    for p in REVIEW_PATHS:
        expected=git("show",head+":"+p)
        if (ROOT/p).read_bytes()!=expected:
            raise ValueError("reviewed revision file mismatch: "+p)
        blob=git("rev-parse",head+":"+p).decode().strip()
        lines.append("reviewed="+p+" "+blob)
    return ("\n".join(lines)+"\n").encode()
def verify_revision(bundle):
    if (bundle/"revision.txt").read_bytes()!=revision_record():
        raise ValueError("reviewed revision envelope mismatch")
    return True
def paths(bundle,f,t):
    d=bundle/f/t
    ext="mjs" if t=="js" else t
    return d/("artifact."+ext),d/"manifest.txt"
def lean_list(b):
    return "["+",".join(str(x) for x in b)+"]"
def evidence(bundle, selections, reject=False):
    lines=["import ProofScript.Theory.Artifact","open ProofScript.Artifact","set_option maxRecDepth 100000","set_option maxHeartbeats 0"]
    for f,t in selections:
        a,m=paths(bundle,f,t)
        bs,meta=a.read_bytes(),m.read_bytes()
        # Untrusted bytes become numeric literals only; selection is a closed enumeration.
        n=f+"_"+t
        lines += [f"def {n}_bytes : Bytes := {lean_list(bs)}",
                  f"def {n}_meta : Bytes := {lean_list(meta)}",
                  f"theorem {n}_checked : checkBundle .{f} .{t} {n}_bytes {n}_meta = {'false' if reject else 'true'} := by decide"]
        if not reject and t=="wasm":
            lines += [f"theorem {n}_grammar : ModuleGrammar (ProofScript.Certified.wProgram (spec .{f}).term) {n}_bytes := bundle_wasm_grammar .{f} _ _ {n}_checked",
                      f"theorem {n}_semantic (d : (spec .{f}).D) (o : ProofScript.Theory.Outcome (ProofScript.Core.Val (spec .{f}).t)) : wasmByteBehavior .{f} {n}_bytes d o ↔ o = .returned ((spec .{f}).source d) := wasm_bundle_end_to_end .{f} _ _ {n}_checked d o"]
        if not reject and t in ("c","js"):
            p="c" if t=="c" else "j"
            grammar="CFileGrammar" if t=="c" else "JFileGrammar"
            lines += [f"theorem {n}_grammar : {grammar} (ProofScript.Certified.{p}Program (spec .{f}).term) {n}_bytes := {p}_bundle_text_grammar .{f} _ _ {n}_checked",
                      f"theorem {n}_semantic (d : (spec .{f}).D) (o : ProofScript.Theory.Outcome (ProofScript.Core.Val (spec .{f}).t)) : {p}TextBehavior .{f} {n}_bytes d o ↔ o = .returned ((spec .{f}).source d) := {p}_bundle_text_end_to_end .{f} _ _ {n}_checked d o"]
        if not reject and f=="inc" and t=="wasm":
            lines += ["theorem inc_exact_property (x : ProofScript.Core.Word) (o : ProofScript.Theory.Outcome ProofScript.Core.Word) : wasmByteBehavior .inc inc_wasm_bytes x o ↔ o = .returned (x+1) := inc_wasm_property _ _ inc_wasm_checked x o",
                      "#print axioms inc_exact_property"]
    return "\n".join(lines)+"\n"
def replay(bundle, selections=None, reject=False):
    selections=selections or [(f,t) for f in FIXTURES for t in TARGETS]
    source=evidence(bundle,selections,reject)
    with tempfile.TemporaryDirectory(prefix="proofscript-replay-") as tmp:
        p=pathlib.Path(tmp)/"Replay.lean"
        p.write_text(source)
        result=subprocess.run(["lake","env","lean",str(p)],cwd=ROOT,text=True,capture_output=True)
        if result.returncode:
            raise RuntimeError("kernel replay failed:\n"+result.stdout+result.stderr)
        if result.stdout: print(result.stdout,end="")
    return True
if __name__=="__main__":
    if len(sys.argv)!=2: raise SystemExit("usage: replay_t7.py BUNDLE_DIRECTORY")
    verify_closure(ROOT)
    bundle=pathlib.Path(sys.argv[1])
    verify_revision(bundle)
    replay(bundle)
    (bundle/"Replay.lean").write_text(evidence(bundle,[(f,t) for f in FIXTURES for t in TARGETS]))
    print("T7_REPLAY_PASS 18 observed byte/manifest pairs; 18 canonical grammar + semantic proofs")
