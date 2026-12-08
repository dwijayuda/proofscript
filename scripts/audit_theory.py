"""Re-elaborate each defining module with theorem prints and a namespace-wide audit.
The temporary source extension is removed even on failure. No edits to tracked
files remain. The audit is CI evidence, not an independent proof checker.
"""
import pathlib
import re
import subprocess

root = pathlib.Path(__file__).resolve().parents[1]
modules = sorted((root / "ProofScript/Theory").glob("*.lean"))
assert {p.stem for p in modules} == {"Foundation", "Translation", "Example", "Core", "C11", "ES2025", "Wasm1", "Certified", "Artifact", "Closeout"}
tail = r'''
open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let allowed : List Name := [``propext, ``Classical.choice, ``Quot.sound]
  let mut count : Nat := 0
  for (n, _) in env.constants.toList do
    if (`ProofScript).isPrefixOf n || n.toString.startsWith "_private.ProofScript." then
      let axs ← collectAxioms n
      logInfo m!"AUDIT {n}: {axs.toList}"
      for ax in axs do
        unless allowed.contains ax do
          throwError "Disallowed axiom: {n} depends on {ax}"
      count := count + 1
  if count == 0 then
    throwError "Empty ProofScript axiom audit"
  logInfo m!"AUDIT_COUNT {count}"
'''
for path in modules:
    original = path.read_text()
    # The namespace sweep covers generated declarations. Explicit prints provide
    # human-readable dependencies for every named top-level declaration.
    ns = re.search(r"^namespace (\S+)", original, re.M).group(1)
    without_comments = re.sub(r"/-.*?-/|--[^\n]*", "", original, flags=re.S)
    forbidden = re.search(r"\b(sorry|admit|native_decide|unsafe|axiom|implemented_by|extern)\b|decide\s*\+native", without_comments)
    if forbidden:
        raise SystemExit(f"Forbidden source token in {path}: {forbidden.group(0)}")
    names = re.findall(r"^(?:def|abbrev|theorem|inductive)\s+(\w+)", original, re.M)
    assert names, path
    prints = "\n".join(f"#print axioms {ns}.{name}" for name in names)
    print(f"=== {path.relative_to(root)}: {len(names)} named declarations ===", flush=True)
    try:
        path.write_text(original + "\n" + prints + "\n" + tail)
        result = subprocess.run(["lake", "env", "lean", str(path.relative_to(root))],
                                cwd=root, text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT)
        print(result.stdout, flush=True)
        if result.returncode:
            raise SystemExit(result.returncode)
        if "AUDIT_COUNT " not in result.stdout:
            raise SystemExit("Missing audit output")
        for name in names:
            full = f"{ns}.{name}"
            # Lean may shorten a name according to context, but these prints are
            # outside the namespace and use qualified constants.
            if not re.search(r"'" + re.escape(full) + r"' (?:depends on axioms:|does not depend on any axioms)", result.stdout):
                raise SystemExit(f"Missing #print axioms evidence for {full}")
    finally:
        path.write_text(original)
print("All defining-module audits passed.", flush=True)

# Negative control: inject an isolated temporary declaration, never into an
# imported or assured module, and require the actual namespace audit to reject it.
import tempfile
with tempfile.TemporaryDirectory(prefix="proofscript-negative-") as temp:
    fixture = pathlib.Path(temp) / "Negative.lean"
    fixture.write_text("import Lean\nnamespace ProofScript.Negative\naxiom forbiddenValue : Nat\ndef bad : Nat := forbiddenValue\nend ProofScript.Negative\n" + tail)
    result = subprocess.run(["lake", "env", "lean", str(fixture)], cwd=root, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode == 0 or "Disallowed axiom:" not in result.stdout or "ProofScript.Negative.forbiddenValue" not in result.stdout:
        print(result.stdout, flush=True)
        raise SystemExit("Negative axiom fixture did not fail for the expected reason")
    print("Negative axiom fixture rejected by defining-module audit.", flush=True)
