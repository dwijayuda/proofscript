"""Independent replay reads observed artifact and manifest bytes. It never calls
the emission executable and never imports proof source supplied by the bundle.
Kernel reduction checks the literal observed bytes against reviewed definitions.
The Python file-to-literal adapter, trusted review checkout and Git object DB
are explicit trust boundaries, not a verified filesystem or Git implementation."""
import pathlib, subprocess, tempfile, sys, stat
ROOT=pathlib.Path(__file__).resolve().parents[1]
BASE="9f5967e956d186d39732c4e97c53f59f6d078ca3"
T7_BASE="38557effbadf350566e449c087041377fff7e78c"
MAX_FILE=65536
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
    p="ProofScript/Theory/Artifact.lean"
    if (closure_root/p).read_bytes()!=git("show",T7_BASE+":"+p):
        raise ValueError("T7 artifact theory mismatch")
    return True
REVIEW_PATHS=("ProofScript/Theory/Artifact.lean","ProofScript.lean","scripts/replay_t7.py",
    "scripts/check_t7.py","tests/t7/Emit.lean","tests/t7/runtime.c","tests/t7/runtime.mjs",
    "ProofScript/Theory/Closeout.lean","scripts/audit_theory.py",".github/workflows/theory.yml",
    "scripts/check_t8.py","tests/t8/Growth.lean")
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
def read_bundle(bundle, relative):
    # Reject symlink components and special files; bounded ordinary file data only.
    # A trusted, quiescent filesystem is still required (no concurrent changes).
    if pathlib.PurePath(relative).is_absolute(): raise ValueError("absolute bundle path")
    path=bundle
    if path.is_symlink() or not path.is_dir():
        raise ValueError("bundle root must be an ordinary directory")
    for component in pathlib.PurePath(relative).parts:
        if component in ("..","."): raise ValueError("invalid relative path")
        path=path/component
        if path.is_symlink(): raise ValueError("bundle symlink rejected: "+str(relative))
    if not stat.S_ISREG(path.stat().st_mode): raise ValueError("not a regular file: "+str(relative))
    with path.open("rb") as handle:
        data=handle.read(MAX_FILE+1)
    if len(data)>MAX_FILE: raise ValueError("bundle file exceeds replay size limit")
    return data

def verify_revision(bundle):
    if read_bundle(bundle,"revision.txt")!=revision_record():
        raise ValueError("reviewed revision envelope mismatch")
    return True
def paths(bundle,f,t):
    d=bundle/f/t
    ext="mjs" if t=="js" else t
    return d/("artifact."+ext),d/"manifest.txt"
def lean_list(b):
    return "["+",".join(str(x) for x in b)+"]"
def evidence(bundle, selections, reject=False):
    lines=["import ProofScript.Theory.Closeout","open ProofScript.Artifact","set_option maxRecDepth 100000","set_option maxHeartbeats 0"]
    for f,t in selections:
        if f not in FIXTURES or t not in TARGETS: raise ValueError("unknown selection")
        a,m=paths(bundle,f,t)
        bs,meta=read_bundle(bundle,a.relative_to(bundle)),read_bundle(bundle,m.relative_to(bundle))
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
                      "#print axioms inc_exact_property",
                      "theorem inc_independent_bytes (x : ProofScript.Core.Word) : ProofScript.Closeout.unaryRun inc_wasm_bytes x = some (ProofScript.Core.sourceInc x) := ProofScript.Closeout.independent_inc_bytes _ _ inc_wasm_checked x",
                      "#print axioms inc_independent_bytes"]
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
    # No writes to the untrusted bundle, and never rely on an existing build cache.
    subprocess.run(["lake","clean"],cwd=ROOT,check=True)
    subprocess.run(["lake","build"],cwd=ROOT,check=True)
    replay(bundle)
    print("T7_REPLAY_PASS 18 observed byte/manifest pairs; 18 canonical grammar + semantic proofs")
