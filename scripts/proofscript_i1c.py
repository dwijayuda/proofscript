"""I1c experimental check/emit/verify for trusted, tracked Lean sources.

The caller supplies the expected revision, scope and declaration; bundles are
data only. Fresh archive builds avoid trusting .olean files from the producer.
The filesystem, Git object database, Python adapter and pinned Lean toolchain
remain explicit trust boundaries. Never run this on an untrusted repository.
"""
import argparse
import contextlib
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ARTIFACTS = ("artifact.c", "artifact.mjs", "artifact.wasm")
FILES = (*ARTIFACTS, "receipt.txt", "manifest.json")
LIMITS = {**dict.fromkeys(ARTIFACTS, 65536), "receipt.txt": 1048576, "manifest.json": 65536}
NAME = re.compile(r"[A-Za-z_][A-Za-z_0-9]*(?:\.[A-Za-z_][A-Za-z_0-9]*)*")
ABI = {
    "entry": "ps_run",
    "argument_order": "original Lean telescope; C/JS identifiers descending",
    "c": "C11; uint32_t unsigned int, 32-bit int and unsigned int; Bool _Bool; Unit uint32_t zero",
    "js": "ECMAScript 2025; exact uint32 Number, Boolean, null Unit",
    "wasm": "Core 1.0; i32 parameters; Bool 0/1; Unit input zero; Unit output no result",
    "assumptions": ["trusted pinned Lean kernel and library", "trusted reviewed source commands and imports",
        "trusted quiescent filesystem, Git and byte adapter", "canonical restricted target grammar",
        "C/JS normative external parser and native toolchain fidelity conditional",
        "sufficient host resources; no arbitrary untrusted code execution"],
    "runtime": "not part of the formal native execution guarantee",
    "runtime_test_modes": ["gcc -std=c11 -O0", "gcc -std=c11 -O2", "clang -std=c11 -O0", "clang -std=c11 -O2", "JS ES module default", "JS --jitless", "Wasm default", "Wasm --liftoff-only", "Wasm --no-liftoff"],
    "budget": "I1c saturating preflight v1; max cost 1024, max artifact 65536 bytes",
    "axioms": ["propext", "Classical.choice", "Quot.sound"],
}

def run(args, cwd=ROOT, **kwargs):
    env = os.environ.copy()
    # The reviewed toolchain and OS remain trusted, but ambient module paths
    # and explicit elan overrides must not silently substitute dependencies.
    for key in ("LEAN_PATH", "LEAN_SRC_PATH", "LEAN_SYSROOT", "ELAN_TOOLCHAIN"):
        env.pop(key, None)
    return subprocess.run(args, cwd=cwd, env=env, check=True, timeout=600, **kwargs)

def git(*args):
    return run(["git", *args], stdout=subprocess.PIPE).stdout

def sha(data):
    return hashlib.sha256(data).hexdigest()

def validate(revision, source, scope, declaration):
    if not re.fullmatch("[0-9a-f]{40}", revision) or git("rev-parse", "HEAD").decode().strip() != revision:
        raise ValueError("PS_EXPECTED_REVISION")
    if git("status", "--porcelain", "--untracked-files=no"):
        raise ValueError("PS_DIRTY_REVIEW_CHECKOUT")
    p = PurePosixPath(source)
    if str(p) != source or p.is_absolute() or ".." in p.parts or p.suffix != ".lean" or not re.fullmatch(r"[A-Za-z0-9_./-]+", source):
        raise ValueError("PS_SOURCE_PATH")
    if not NAME.fullmatch(scope) or not NAME.fullmatch(declaration) or not declaration.startswith(scope + "."):
        raise ValueError("PS_DECLARATION")
    mode = git("ls-tree", revision, "--", source).decode().split()
    if not mode or mode[0] not in ("100644", "100755") or mode[1] != "blob":
        raise ValueError("PS_SOURCE_NOT_TRACKED")
    return git("show", revision + ":" + source)

def safe_parent(path):
    if ".." in Path(path).parts:
        raise ValueError("PS_PATH_TRAVERSAL")
    path = Path(os.path.abspath(path))
    for p in reversed([path, *path.parents]):
        if p.is_symlink():
            raise ValueError("PS_SYMLINK")
    return path

def read_files(bundle):
    bundle = safe_parent(bundle)
    if not bundle.is_dir() or {p.name for p in bundle.iterdir()} != set(FILES):
        raise ValueError("PS_BUNDLE_LAYOUT")
    result = {}
    for name in FILES:
        p = bundle / name
        if p.is_symlink() or not stat.S_ISREG(p.lstat().st_mode):
            raise ValueError("PS_BUNDLE_FILE")
        with p.open("rb") as f:
            data = f.read(LIMITS[name] + 1)
        if len(data) > LIMITS[name]:
            raise ValueError("PS_BUNDLE_SIZE")
        result[name] = data
    return result

def receipt_abi(receipt):
    # A small, bounded metadata view only; proof text is never interpreted.
    head = receipt.decode("utf-8", errors="strict").splitlines()[:4]
    if len(head) != 4 or head[0] != "PS-Scalar-0.1 / I1c candidate v1" or not head[1].startswith("source=") or not head[2].startswith("signature=") or not head[3].startswith("result="):
        raise ValueError("PS_RECEIPT_ABI")
    raw = head[2][len("signature="):]
    signature = raw.split(",") if raw else []
    result = head[3][len("result="):]
    allowed = {"bool", "word", "unit"}
    if len(signature) > 16 or any(x not in allowed for x in signature) or result not in allowed:
        raise ValueError("PS_RECEIPT_ABI")
    return {"arguments": signature, "result": result}

def metadata(revision, source, scope, declaration, source_bytes, files):
    return (json.dumps({
        "format": "proofscript-i1c-candidate-v1",
        "revision": revision, "tree": git("rev-parse", revision + "^{tree}").decode().strip(),
        "source_path": source, "source_sha256": sha(source_bytes),
        "scope": scope, "declaration": declaration,
        "toolchain": git("show", revision + ":lean-toolchain").decode().strip(),
        "abi": {**ABI, **receipt_abi(files["receipt.txt"])}, "files": {name: sha(files[name]) for name in (*ARTIFACTS, "receipt.txt")},
    }, sort_keys=True, separators=(",", ":"), ensure_ascii=True) + "\n").encode()

def verify_snapshot(root, revision):
    """Compare every archived tracked blob with the expected Git tree.
    Called before any build, not after generated caches are created."""
    entries = git("ls-tree", "-r", "-z", revision).split(b"\0")
    expected = set()
    for entry in entries:
        if not entry:
            continue
        info, raw = entry.split(b"\t", 1)
        mode, kind, oid = info.split()
        relative = raw.decode("utf-8", errors="strict")
        p = PurePosixPath(relative)
        if p.is_absolute() or ".." in p.parts or mode not in (b"100644", b"100755") or kind != b"blob":
            raise ValueError("PS_SNAPSHOT_ENTRY")
        path = root / relative
        if path.is_symlink() or not path.is_file():
            raise ValueError("PS_SNAPSHOT_FILE " + relative)
        data = path.read_bytes()
        actual = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
        if actual.encode() != oid:
            raise ValueError("PS_SNAPSHOT_BLOB " + relative)
        expected.add(relative)
    actual = {p.relative_to(root).as_posix() for p in root.rglob("*") if p.is_file()}
    if actual != expected:
        raise ValueError("PS_SNAPSHOT_INVENTORY")
    print("I1C_SNAPSHOT_PASS", len(expected), "tracked blobs", flush=True)

@contextlib.contextmanager
def workspace(revision):
    with tempfile.TemporaryDirectory(prefix="proofscript-i1c-") as tmp:
        root = Path(tmp)
        # The tree is caller-trusted; exclude symlinks/special entries even here.
        archive = git("archive", "--format=tar", revision)
        with tarfile.open(fileobj=io.BytesIO(archive)) as tf:
            for member in tf:
                p = PurePosixPath(member.name)
                if p.is_absolute() or ".." in p.parts or not (member.isdir() or member.isfile()):
                    raise ValueError("PS_REVIEW_TREE_PATH")
                tf.extract(member, root)
        verify_snapshot(root, revision)
        if (root / ".lake").exists() or (root / ".i1c-work").exists():
            raise ValueError("PS_STALE_CACHE")
        pin = (root / "lean-toolchain").read_text().strip().split(":")[-1].removeprefix("v")
        version = run(["lean", "--version"], root, stdout=subprocess.PIPE).stdout.decode()
        if f"version {pin}," not in version:
            raise ValueError("PS_TOOLCHAIN_VERSION " + version)
        run(["lake", "update"], root)
        manifest = json.loads((root / "lake-manifest.json").read_text())
        if manifest["packages"] != []:
            raise ValueError("PS_EXTERNAL_DEPENDENCY")
        run(["lake", "build", "ProofScript.ArtifactPipeline"], root)
        yield root

def lean_env(root, module_dir, *args):
    # Fixed shell program: no source or manifest strings are evaluated as shell.
    try:
        result = run(["lake", "env", "bash", "-c", 'export LEAN_PATH="$1:$LEAN_PATH"; shift; exec "$@"',
            "ps", str(module_dir), *args], root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    except subprocess.CalledProcessError as e:
        raise ValueError("PS_LEAN_FAILURE\n" + (e.stdout or "")) from e
    if result.stdout:
        print(result.stdout, end="", flush=True)

def lean_string(s):
    # Generated paths are controlled POSIX temp paths, not bundle input.
    return json.dumps(str(s), ensure_ascii=True)

def execute_many(root, source, scope, selections, mode):
    """One fresh source module and one fresh kernel replay for the entire batch.

    Selections are caller-trusted declaration names and (verify only) inert
    artifact bytes. No bundle-supplied code, proof or module is imported.
    A batch must succeed in full before any result can be published.
    """
    if mode not in ("check", "emit", "verify"):
        raise ValueError("PS_MODE")
    names = [n for n, _ in selections]
    if not names or len(names) > 32 or len(set(names)) != len(names):
        raise ValueError("PS_BATCH_SELECTION")
    if not NAME.fullmatch(scope) or any(not NAME.fullmatch(n) or not n.startswith(scope + ".") for n in names):
        raise ValueError("PS_DECLARATION")
    work = root / ".i1c-work"
    work.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="run-", dir=work) as tmp:
        d = Path(tmp)
        lean_env(root, d, "lean", "-o", str(d / "I1cInput.olean"), str(root / source))
        lines = ["import ProofScript.ArtifactPipeline", "import I1cInput",
                 "open Lean Meta Elab Command",
                 "set_option maxRecDepth 100000",
                 "set_option maxHeartbeats 8000000"]
        receipts = {}
        outputs = {}
        for i, (declaration, files) in enumerate(selections):
            folder = d / str(i)
            folder.mkdir()
            out = folder / "data"
            out.mkdir()
            receipt = folder / "receipt.txt"
            if mode == "verify":
                for name in ARTIFACTS:
                    data = files[name]
                    if len(data) > LIMITS[name]:
                        raise ValueError("PS_BUNDLE_SIZE")
                    (out / name).write_bytes(data)
                arguments = f"{lean_string(out)} {lean_string(receipt)}"
            elif mode == "emit":
                arguments = lean_string(out)
                receipt = out / "receipt.txt"
            else:
                arguments = lean_string(receipt)
            receipts[declaration] = receipt
            outputs[declaration] = out
            # Separate command heartbeats, identical source-specific proof
            # names in single or batch mode. Nothing from the bundle is code.
            lines += ["run_cmd liftTermElabM do",
                      f"  ProofScript.ArtifactPipeline.{mode} "
                      + chr(96) + scope + " " + chr(96) + declaration + " " + arguments]
        driver = d / "I1cDriver.lean"
        driver.write_text("\n".join(lines) + "\n")
        lean_env(root, d, "lean", "-o", str(d / "I1cDriver.olean"), str(driver))
        lean_env(root, d, "leanchecker", "--fresh", "I1cDriver")
        results = {}
        for declaration in names:
            result = {"receipt.txt": receipts[declaration].read_bytes()}
            if mode == "emit":
                result.update({name: (outputs[declaration] / name).read_bytes() for name in ARTIFACTS})
            for name, data in result.items():
                if len(data) > LIMITS[name]:
                    raise ValueError("PS_OUTPUT_SIZE")
            results[declaration] = result
        return results


def execute(root, source, scope, declaration, mode, files=None):
    return execute_many(root, source, scope, [(declaration, files)], mode)[declaration]

def write_bundle(path, files):
    dest = safe_parent(path)
    if dest.exists() or not dest.parent.is_dir():
        raise ValueError("PS_OUTPUT_EXISTS_OR_PARENT")
    with tempfile.TemporaryDirectory(prefix=".i1c-stage-", dir=dest.parent) as tmp:
        stage = Path(tmp) / "bundle"
        stage.mkdir()
        for name in FILES:
            (stage / name).write_bytes(files[name])
        stage.rename(dest)

def verify_in_workspace(root, revision, source, scope, declaration, source_bytes, files):
    if files["manifest.json"] != metadata(revision, source, scope, declaration, source_bytes, files):
        raise ValueError("PS_MANIFEST_MISMATCH")
    if (root / source).read_bytes() != source_bytes:
        raise ValueError("PS_SOURCE_MISMATCH")
    result = execute(root, source, scope, declaration, "verify", files)
    if result["receipt.txt"] != files["receipt.txt"]:
        raise ValueError("PS_RECEIPT_MISMATCH")
    return result

def operation(mode, revision, source, scope, declaration, bundle=None):
    source_bytes = validate(revision, source, scope, declaration)
    files = read_files(bundle) if mode == "verify" else None
    if files is not None and files["manifest.json"] != metadata(revision, source, scope, declaration, source_bytes, files):
        raise ValueError("PS_MANIFEST_MISMATCH")
    with workspace(revision) as root:
        if (root / source).read_bytes() != source_bytes:
            raise ValueError("PS_SOURCE_MISMATCH")
        result = (verify_in_workspace(root, revision, source, scope, declaration, source_bytes, files)
                  if mode == "verify" else execute(root, source, scope, declaration, mode, files))
    if mode == "emit":
        result["manifest.json"] = metadata(revision, source, scope, declaration, source_bytes, result)
        write_bundle(bundle, result)
    return result

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode", choices=("check", "emit", "verify"))
    p.add_argument("--revision", required=True)
    p.add_argument("--source", required=True)
    p.add_argument("--scope", required=True)
    p.add_argument("--declaration", required=True)
    p.add_argument("--bundle", type=Path)
    a = p.parse_args()
    if (a.mode == "check") != (a.bundle is None):
        p.error("emit/verify require --bundle; check does not accept it")
    try:
        operation(a.mode, a.revision, a.source, a.scope, a.declaration, a.bundle)
    except (ValueError, OSError, subprocess.SubprocessError) as e:
        print(f"PS_REFUSED {e}", file=sys.stderr)
        return 1
    print(f"PS_{a.mode.upper()}_PASS {a.declaration}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
