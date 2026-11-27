import Canonical.Semantics

open Canonical

def readExpr (target : Target) (path : String) : IO Expr := do
  let s ← IO.FS.readFile path
  match reconstruct target s with
  | some e => return e
  | none => throw (IO.userError ("unsupported/noncanonical source: " ++ path))

def writeWasm (path : String) (e : Expr) : IO Unit :=
  IO.FS.writeBinFile path (wasmBytes e)

def main (args : List String) : IO UInt32 := do
  match args with
  | ["build", source, out] =>
    let e ← readExpr .ps source
    IO.FS.createDirAll out
    for (t, name) in [(Target.lean,"Calc.lean"),(.rust,"calc.rs"),(.python,"calc.py"),(.js,"calc.mjs")] do
      IO.FS.writeFile (out ++ "/" ++ name) (emit t e)
    writeWasm (out ++ "/reference.wasm") e
    IO.println "generated (not certified): Lean, Rust, Python, JS, reference Wasm"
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
  | _ =>
    IO.eprintln "usage: canonical build SOURCE.ps OUTDIR | canonical verify TARGET SOURCE REFERENCE.ps OUT.wasm"
    return 2
