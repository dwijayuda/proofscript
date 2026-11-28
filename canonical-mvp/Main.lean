import Canonical.Binary
import Canonical.MoreTargets
import Canonical.Certificate
import Canonical.MemorySpec
import Canonical.ScopeText
import Canonical.Certified

open Canonical

def readExpr (target : Target) (path : String) : IO Expr := do
  let (_, e) ← Certificate.readSource path target
  return e

def writeWasm (path : String) (e : Expr) : IO Unit :=
  IO.FS.writeBinFile path (wasmBytes e)

def main (args : List String) : IO UInt32 := do
  match args with
  | ["build-framed", source, out] =>
    let source ← IO.FS.readFile source
    let some bytes := Frames.build source |
      throw (IO.userError "unsupported or ill-typed framed source")
    IO.FS.writeBinFile out bytes
    return 0
  | [command, source, out] =>
    unless command == "build" || command == "build-performance" do
      throw (IO.userError "unknown source generation command")
    let p ← readExpr .ps source
    let e := if command == "build-performance" then Certificate.optimize p else p
    unless infer e == infer p do throw (IO.userError "generation changed the result type")
    IO.FS.createDirAll out
    for (t, name) in [(Target.lean,"Calc.lean"),(.rust,"calc.rs"),(.python,"calc.py"),(.js,"calc.mjs"),(.ts,"calc.ts"),(.php,"calc.php"),(.c,"calc.c"),(.go,"calc.go"),(.lua,"calc.lua")] do
      IO.FS.writeFile (out ++ "/" ++ name) (emit t e)
    if command == "build-performance" then
      IO.FS.writeFile (out ++ "/normalized.ps") (emit .ps e)
    writeWasm (out ++ "/reference.wasm") e
    IO.println "generated (not certified): Lean, Rust, Python, JS, TS, PHP, C, Go, Lua, reference Wasm"
    return 0
  | ["verify", target, source, reference, out] =>
    let some t := Target.ofString target | throw (IO.userError "unsupported target")
    let candidate ← readExpr t source
    let expected ← readExpr .ps reference
    if candidate != expected then
      throw (IO.userError "canonical IR mismatch (not a semantic inequivalence proof)")
    writeWasm out candidate
    IO.println "canonical IR match; Wasm emitted; target semantic bridge not certified"
    return 0
  | ["inspect", source, xs, ys] =>
    let some x := xs.toNat? | throw (IO.userError "invalid x")
    let some y := ys.toNat? | throw (IO.userError "invalid y")
    if x >= modulus || y >= modulus then throw (IO.userError "input outside UInt32")
    let bytes ← IO.FS.readBinFile source
    let input := bytes.data.toList.map UInt8.toNat
    match decodeModule input with
    | some code =>
      let some [value] := run x y code [] | throw (IO.userError "invalid scalar execution")
      IO.println value
      return 0
    | none =>
      let some functions := Frames.decode input |
        throw (IO.userError "unsupported or malformed canonical Wasm")
      match Frames.runModule functions x y with
      | some value => IO.println value; return 0
      | none => IO.eprintln "canonical Wasm trapped"; return 3
  | [command, profile, target, reference, candidate, referenceWasm, candidateWasm, specification, output] =>
    unless command == "attest" || command == "check-attestation" do
      throw (IO.userError "unknown command")
    let some profile := Certificate.Profile.parse profile |
      throw (IO.userError "unsupported attestation profile (use model, compatible or performance)")
    let fresh ← Certificate.manifest profile target specification reference candidate referenceWasm candidateWasm
    if command == "attest" then
      IO.FS.writeFile output fresh
    else
      let stored ← IO.FS.readBinFile output
      unless stored.data == fresh.toUTF8.data do throw (IO.userError "attestation does not match")
      IO.println "attestation verified"
    return 0
  | _ =>
    IO.eprintln "usage: canonical (build|build-performance) SOURCE.ps OUTDIR | canonical verify TARGET SOURCE REFERENCE.ps OUT.wasm | canonical inspect FILE.wasm X Y"
    IO.eprintln "       canonical (attest|check-attestation) (model|compatible|performance) TARGET REFERENCE.ps CANDIDATE REFERENCE.wasm CANDIDATE.wasm SPEC_DIR MANIFEST"
    IO.eprintln "       canonical build-framed SOURCE.ps OUT.wasm"
    return 2
