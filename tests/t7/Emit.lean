import ProofScript.Theory.Artifact

open ProofScript.Artifact

def fixtures : List Fixture := [.inc,.update,.below,.allowed,.unit,.nested]
def targets : List Target := [.c,.js,.wasm]

def writeBytes (p : System.FilePath) (bs : Bytes) : IO Unit := do
  unless bs.all (· < 256) do throw (IO.userError "non-byte")
  IO.FS.writeBinFile p ⟨(bs.map UInt8.ofNat).toArray⟩

def main (args : List String) : IO Unit := do
  let [out] := args | throw (IO.userError "expected output directory")
  for f in fixtures do
    for t in targets do
      let dir : System.FilePath := System.FilePath.mk out / fixtureName f / targetName t
      IO.FS.createDirAll dir
      unless checkBundle f t (bundleBytes f t) (manifest f t) do
        throw (IO.userError "emission refused")
      let ext := if t == .js then "mjs" else targetName t
      writeBytes (dir / ("artifact." ++ ext)) (bundleBytes f t)
      writeBytes (dir / "manifest.txt") (manifest f t)
  IO.println "T7_EMIT_PASS 18 canonical artifact/manifest pairs"
