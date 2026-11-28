import Canonical.Binary
import Canonical.NativePrimitives
import Canonical.Scope
import Canonical.Extract
import Canonical.Certificate
import Canonical.Framing
import Canonical.WasmSpec
import Canonical.SourceProof
import Main
import Lean.Util.CollectAxioms

open Lean Elab Command

run_cmd do
  let env ← getEnv
  let modules := #[`Canonical, `Canonical.Grammar, `Canonical.Semantics,
                   `Canonical.Binary, `Canonical.MoreTargets, `Canonical.Scope, `Canonical.Extract, `Canonical.Certificate,
                   `Canonical.Framing, `Canonical.WasmSpec, `Canonical.SourceProof, `Canonical.ScopeText,
                   `Canonical.Frames, `Canonical.FrameProof, `Canonical.FrameCorrectness,
                   `Canonical.MemorySpec, `Canonical.Certified, `Canonical.NativePrimitives, `Main]
  let allowed := #[`propext, `Classical.choice, `Quot.sound]
  let declarations := env.constants.toList.filter fun (name, _) =>
    match env.getModuleIdxFor? name with
    | some idx => modules.contains env.allImportedModuleNames[idx.toNat]!
    | none => false
  let mut theorems := #[]
  for (name, declaration) in declarations do
    if let .thmInfo _ := declaration then
      if name.isInternal then continue
      let axioms ← Lean.collectAxioms name
      for dependency in axioms do
        unless allowed.contains dependency do
          throwError "Unapproved proof dependency {dependency} in {name}"
      let dependencies := (axioms.map Name.toString).qsort (· < ·)
      theorems := theorems.push (name.toString ++ " | " ++
        (if dependencies.isEmpty then "none" else String.intercalate ", " dependencies.toList))
  if theorems.isEmpty then throwError "No project theorems found"
  liftIO <| IO.println s!"Checked {theorems.size} named project theorems."
  for entry in theorems.qsort (· < ·) do
    liftIO <| IO.println entry
