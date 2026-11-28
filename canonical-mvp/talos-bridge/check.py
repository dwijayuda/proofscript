"""Check ProofScript Wasm against pinned Talos validation and small-step semantics."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
PIN = "33d92eb2ce0c90786dfc58ee9e590e3c74079024"
TOOLCHAIN = "leanprover/lean4:v4.36.0"
SAMPLE_SOURCE = ROOT/"examples/LeanScaled.lean"
SAMPLE_WASM = ROOT/"examples/generated/lean-scaled/direct.wasm"
SNAPSHOT = ROOT/"examples/external-proof/lean-scaled.json"

LAKEFILE = """name = "proofscript_talos_check"
defaultTargets = ["Artifact"]

[[lean_lib]]
name = "Interpreter"
srcDir = "talos/interpreter"

[[lean_lib]]
name = "Artifact"
"""


def run(*args, cwd, capture=False, check=True):
    return subprocess.run(args, cwd=cwd, check=check, text=True,
                          stdout=subprocess.PIPE if capture else None)


def project(work, existing):
    if existing is None:
        checkout = work/"talos"
        run("git", "init", "-q", checkout, cwd=work)
        run("git", "fetch", "--depth=1", "https://github.com/cajal-technologies/talos.git",
            PIN, cwd=checkout)
        run("git", "checkout", "--detach", "FETCH_HEAD", cwd=checkout)
        (work/"lakefile.toml").write_text(LAKEFILE)
        (work/"lean-toolchain").write_text(TOOLCHAIN + "\n")
        (work/"Artifact.lean").write_bytes((HERE/"Artifact.lean").read_bytes())
        run("lake", "build", cwd=work)
        return work, None
    existing = existing.resolve()
    commit = run("git", "rev-parse", "HEAD", cwd=existing, capture=True).stdout.strip()
    if commit != PIN or run("git", "status", "--porcelain", "--", "Interpreter",
                            cwd=existing, capture=True).stdout:
        raise SystemExit("the existing Talos interpreter must match the pinned sources")
    run("lake", "build", "+Interpreter.Wasm.SmallStep", "+Interpreter.Wasm.Validate", cwd=existing)
    run("lake", "env", "lean", f"--root={HERE}", "-o", work/"Artifact.olean",
        HERE/"Artifact.lean", cwd=existing)
    return existing, work


def validate(source, artifact, definition, driver, cwd, extra, reject_reason=None):
    driver.write_text("import Artifact\n\n" + source + "\n" +
        "#proofscript_talos " + json.dumps(str(artifact)) + " for " + definition +
        " as artifactExecution\n#print axioms artifactExecution\n#print artifactExecution\n")
    if extra is None:
        args = ["lake", "env", "lean", driver]
    else:
        args = ["lake", "env", "bash", "-c",
                'export LEAN_PATH="$1:$LEAN_PATH"; exec lean "$2"', "_", extra, driver]
    result = run(*args, cwd=cwd, capture=True, check=False)
    if reject_reason is not None:
        if result.returncode == 0 or reject_reason not in result.stdout:
            raise SystemExit(f"incorrect checker result for changed artifact: {result.stdout}")
        return
    if result.returncode != 0:
        raise SystemExit(result.stdout)
    return result.stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--existing-interpreter", type=Path)
    parser.add_argument("--source", type=Path, default=SAMPLE_SOURCE)
    parser.add_argument("--wasm", type=Path, default=SAMPLE_WASM)
    parser.add_argument("--definition", default="scaled")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--check", action="store_true")
    modes.add_argument("--write", action="store_true")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*",
                        args.definition):
        parser.error("definition must be a Lean identifier")
    if (args.check or args.write) and (args.source.resolve(), args.wasm.resolve(), args.definition) != (
            SAMPLE_SOURCE, SAMPLE_WASM, "scaled"):
        parser.error("snapshot modes use the committed lean-scaled source and Wasm")
    version = run("lean", "--version", cwd=ROOT, capture=True).stdout
    if not version.startswith("Lean (version 4.36.0,"):
        parser.error(f"expected {TOOLCHAIN}, got {version.strip()}")
    source = args.source.resolve().read_bytes()
    artifact = args.wasm.resolve().read_bytes()
    with tempfile.TemporaryDirectory(prefix="proofscript-talos-") as tmp:
        work = Path(tmp)
        cwd, extra = project(work, args.existing_interpreter)
        driver = work/"CheckedArtifact.lean"
        # Check and hash the same byte buffers.
        saw = work/"checked.wasm"
        saw.write_bytes(artifact)
        proof = validate(source.decode(), saw, args.definition, driver, cwd, extra)
        if artifact == SAMPLE_WASM.read_bytes():
            # Preserve validity and layout while changing the word constant.
            pattern = bytes.fromhex("419180808000")
            assert artifact.count(pattern) == 1
            saw.write_bytes(artifact.replace(pattern, bytes.fromhex("419280808000")))
            validate(source.decode(), saw, args.definition, driver, cwd, extra,
                     reject_reason="the artifact does not compute the Lean definition")
            # Preserve the binary grammar but underflow the validator's operand stack.
            local_get = bytes.fromhex("2000419180808000")
            assert artifact.count(local_get) == 1
            saw.write_bytes(artifact.replace(local_get, bytes.fromhex("6a6c419180808000")))
            validate(source.decode(), saw, args.definition, driver, cwd, extra,
                     reject_reason="Talos rejected the Wasm module")
        saw.write_bytes(b"\xff" + artifact[1:])
        validate(source.decode(), saw, args.definition, driver, cwd, extra,
                 reject_reason="unsupported arithmetic Wasm artifact")
        evidence = {
            "profile": "talos-checked-scalar",
            "abi": "calc(i32,i32)->i32",
            "scope": "closed UInt32 arithmetic, one exported function, no effects or imports",
            "sourceSha256": hashlib.sha256(source).hexdigest(),
            "wasmSha256": hashlib.sha256(artifact).hexdigest(),
            "checkerSha256": hashlib.sha256((HERE/"Artifact.lean").read_bytes()).hexdigest(),
            "runnerSha256": hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
            "lean": TOOLCHAIN,
            "talosCommit": PIN,
            "proof": proof,
            "assumptions": ["Real engines must implement the corresponding Wasm rules.",
                            "The host must pass and receive the stated i32 bit patterns."],
        }
        text = json.dumps(evidence, indent=2) + "\n"
        if args.check:
            if text != SNAPSHOT.read_text():
                raise SystemExit("Talos proof evidence differs from the snapshot")
        elif args.write:
            SNAPSHOT.parent.mkdir(exist_ok=True)
            SNAPSHOT.write_text(text)
        else:
            print(text, end="")
    print("PASS: actual Wasm bytes, independent Talos validation, ABI and all-input execution")


if __name__ == "__main__":
    main()
