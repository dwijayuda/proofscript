import Canonical.Binary
import Canonical.MoreTargets
import Canonical.Scope

open Canonical

def readExpr (target : Target) (path : String) : IO Expr := do
  let s ← IO.FS.readFile path
  let parsed := if let .ps := target then reconstruct target s <|> Scope.reconstruct s
    else reconstruct target s
  match parsed with
  | some e => return e
  | none => throw (IO.userError ("unsupported/noncanonical source: " ++ path))

def writeWasm (path : String) (e : Expr) : IO Unit :=
  IO.FS.writeBinFile path (wasmBytes e)

def main (args : List String) : IO UInt32 := do
  match args with
  | ["build", source, out] =>
    let e ← readExpr .ps source
    IO.FS.createDirAll out
    for (t, name) in [(Target.lean,"Calc.lean"),(.rust,"calc.rs"),(.python,"calc.py"),(.js,"calc.mjs"),(.ts,"calc.ts"),(.php,"calc.php"),(.c,"calc.c"),(.go,"calc.go"),(.lua,"calc.lua")] do
      IO.FS.writeFile (out ++ "/" ++ name) (emit t e)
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
    let some is := decodeModule (bytes.data.toList.map UInt8.toNat) |
      throw (IO.userError "unsupported/malformed canonical Wasm")
    match run x y is [] with
    | some [v] => IO.println v; return 0
    | _ => throw (IO.userError "invalid stack result")
  | _ =>
    IO.eprintln "usage: canonical build SOURCE.ps OUTDIR | canonical verify TARGET SOURCE REFERENCE.ps OUT.wasm | canonical inspect FILE.wasm X Y"
    return 2
