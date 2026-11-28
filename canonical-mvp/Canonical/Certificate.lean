import Canonical.Binary
import Canonical.NativePrimitives
import Canonical.WasmSpec
import Canonical.SourceProof
import Canonical.ScopeText
import Canonical.MemorySpec
import Canonical.Certified
import Lean.Data.Json
import Lean.Util.CollectAxioms

namespace Canonical.Certificate

open Lean

inductive Profile where
  | model | compatible | performance

def Profile.parse : String → Option Profile
  | "model" => some .model
  | "compatible" => some .compatible
  | "performance" => some .performance
  | _ => none

def Profile.label : Profile → String
  | .model => "model"
  | .compatible => "compatible"
  | .performance => "performance"

def Profile.assurance : Profile → String
  | .model => "model-verified-canonical-scalar"
  | .compatible => "artifact-identity-only"
  | .performance => "model-verified-neutral-operation-elision"

-- Restricted performance profile: recursively eliminate only neutral
-- scalar operations. The same canonical emitter handles the new IR.
def optimize : Canonical.Expr → Canonical.Expr
  | .add a b =>
    if a = .lit 0 then optimize b
    else if b = .lit 0 then optimize a
    else .add (optimize a) (optimize b)
  | .mul a b =>
    if a = .lit 1 then optimize b
    else if b = .lit 1 then optimize a
    else .mul (optimize a) (optimize b)
  | .eq a b => .eq (optimize a) (optimize b)
  | .lt a b => .lt (optimize a) (optimize b)
  | .ite c a b => .ite (optimize c) (optimize a) (optimize b)
  | e => e

theorem optimize_correct (e : Canonical.Expr) (x y : Nat) :
    eval x y (optimize e) = eval x y e := by
  induction e with
  | x | y | lit _ | bool _ => rfl
  | eq a b ia ib | lt a b ia ib => simp [optimize, eval, ia, ib]
  | ite c a b ic ia ib => simp [optimize, eval, ic, ia, ib]
  | add a b ia ib | mul a b ia ib =>
    have h0 : 0 % modulus = 0 := rfl
    have h1 : 1 % modulus = 1 := rfl
    simp only [optimize]
    split
    · rename_i h
      subst a
      simp [eval, h0, h1, ib, Nat.mod_eq_of_lt (eval_in_range b x y)]
    · split
      · rename_i h
        subst b
        simp [eval, h0, h1, ia, Nat.mod_eq_of_lt (eval_in_range a x y)]
      · simp [eval, ia, ib]

def Profile.expected : Profile → Canonical.Expr → Canonical.Expr
  | .performance => optimize
  | _ => id

def Profile.deviations : Profile → List String
  | .performance =>
    ["Neutral arithmetic operations may be elided; candidate IR and Wasm bytes may differ.",
     "The evaluation equality is proved for the Lean IR model. Performance measurements are outside this attestation."]
  | _ => []

private def sha256Process (input : ByteArray) : IO (IO.Process.Child
    {stdin := .null, stdout := .piped, stderr := .inherit}) := do
  let child ← IO.Process.spawn {cmd := "sha256sum", stdin := .piped, stdout := .piped}
  let (stream, process) ← child.takeStdin
  stream.write input
  stream.flush
  return process

def sha256 (input : ByteArray) : IO String := do
  let process ← sha256Process input
  let output ← process.stdout.readToEnd
  let digest := output.take 64
  unless (← process.wait) == 0 && digest.length == 64 &&
      digest.toList.all (fun c => c.isDigit || ('a' ≤ c && c ≤ 'f')) do
    throw (IO.userError "sha256sum failed")
  return digest

-- Collect from the build environment itself, never from a proof sidecar.
elab "canonical_proof_ledger%" : term => do
  let names := [``accepted_source_is_canonical, ``accepted_source_typechecks, ``source_text_roundtrip,
    ``compile_correct, ``decoded_compilation_correct, ``Scope.lower_program_correct, ``Scope.program_roundtrip,
    ``decode_module_roundtrip, ``decoded_bytes_roundtrip, ``WasmSpec.compiled_bytes_result,
    ``Frames.decoded_module_bytes, ``Frames.framed_bytes_preserve,
    ``Frames.checked_pair_traps, ``MemorySpec.cell_preserves_word,
    ``Certified.checked_extraction_executes,
    ``python_model_correct, ``rust_model_correct, ``js_model_correct,
    ``ts_model_correct, ``c_model_correct, ``go_model_correct, ``lua_model_correct,
    ``php_word_model_correct, ``php_signed_bounds, ``php_signed_residue,
    ``NativePrimitives.accepted_js_preserves, ``NativePrimitives.accepted_php_preserves,
    ``NativePrimitives.signed_product_fits, ``NativePrimitives.low_mask, ``optimize_correct]
  let entries ← names.mapM fun name => do
    let axioms ← Lean.collectAxioms name
    unless axioms.all (fun a => a == `propext || a == `Classical.choice || a == `Quot.sound) do
      throwError "unapproved axiom dependencies in {name}"
    return (name.toString, (axioms.map Name.toString).toList.mergeSort (· ≤ ·))
  return toExpr entries

def proofLedger : List (String × List String) := canonical_proof_ledger%

def sourceFiles : List String :=
  ["lean-toolchain", "lakefile.toml", "Canonical.lean", "Main.lean",
   "Canonical/Grammar.lean", "Canonical/Semantics.lean", "Canonical/Binary.lean",
   "Canonical/MoreTargets.lean", "Canonical/Scope.lean", "Canonical/Extract.lean",
   "Canonical/Framing.lean", "Canonical/WasmSpec.lean", "Canonical/SourceProof.lean",
   "Canonical/Certificate.lean", "Canonical/ScopeText.lean", "Canonical/Frames.lean",
   "Canonical/FrameProof.lean", "Canonical/FrameCorrectness.lean",
   "Canonical/MemorySpec.lean", "Canonical/Certified.lean", "Canonical/NativePrimitives.lean"]

def specificationFiles (root : System.FilePath) : IO Json := do
  let hashes ← sourceFiles.mapM fun path => do
    let bytes ← IO.FS.readBinFile (root / System.FilePath.mk path)
    return (path, toJson (← sha256 bytes))
  return Json.mkObj hashes

def readSource (file : System.FilePath) (target : Target) : IO (ByteArray × Canonical.Expr) := do
  let bytes ← IO.FS.readBinFile file
  let some source := String.fromUTF8? bytes | throw (IO.userError "source must be UTF-8")
  let some e := reconstructSource target source |
    throw (IO.userError s!"unsupported/noncanonical source: {file}")
  return (bytes, e)

def evidence (profile : Profile) : Json :=
  match profile with
  | .model | .performance => Json.mkObj (proofLedger.map fun (name, axioms) => (name, toJson axioms))
  | .compatible => Json.mkObj []

def manifest (profile : Profile) (targetLabel : String)
    (specification reference candidate referenceWasm candidateWasm : System.FilePath) : IO String := do
  let some target := Target.ofString targetLabel | throw (IO.userError "unsupported target")
  let (referenceBytes, p) ← readSource reference .ps
  let (candidateBytes, q) ← readSource candidate target
  unless profile.expected p == q && infer p == infer q do
    throw (IO.userError "candidate IR does not satisfy the requested profile")
  let r ← IO.FS.readBinFile referenceWasm
  let c ← IO.FS.readBinFile candidateWasm
  unless r.data == (wasmBytes p).data && c.data == (wasmBytes q).data do
    throw (IO.userError "Wasm bytes differ from fresh canonical compilation")
  unless (decodeModule (r.data.toList.map UInt8.toNat)).isSome &&
      (decodeModule (c.data.toList.map UInt8.toNat)).isSome do
    throw (IO.userError "Wasm did not pass canonical module decoding")
  let spec ← specificationFiles specification
  let specsSha ← sha256 spec.compress.toUTF8
  let artifactHashes := Json.mkObj [
    ("referenceSourceSha256", toJson (← sha256 referenceBytes)),
    ("candidateSourceSha256", toJson (← sha256 candidateBytes)),
    ("referenceWasmSha256", toJson (← sha256 r)),
    ("candidateWasmSha256", toJson (← sha256 c))]
  let document := Json.mkObj [
    ("schema", toJson "proofscript-artifact-attestation-1"),
    ("profile", toJson profile.label),
    ("assurance", toJson profile.assurance),
    ("target", toJson targetLabel),
    ("deviations", toJson profile.deviations),
    ("abi", toJson "calc(i32,i32)->i32; unsigned inputs; Boolean results 0 or 1"),
    ("semantics", toJson "UInt32 modular arithmetic, Boolean comparisons, lazy branches; pure normalization"),
    ("artifacts", artifactHashes),
    ("specificationFiles", spec),
    ("specificationSha256", toJson specsSha),
    ("toolchain", Json.mkObj [("lean", toJson Lean.versionString), ("digest", toJson "SHA-256")]),
    ("proofDependencies", evidence profile),
    ("validation", Json.mkObj [
      ("actualSourceReconstruction", toJson true), ("irIdentity", toJson (p == q)),
      ("profileIrMatch", toJson true),
      ("freshWasmMatch", toJson true), ("canonicalModuleDecode", toJson true),
      ("nativeRuntime", toJson "unmeasured by this command"),
      ("officialWasmCorrespondence", toJson "open")]),
    ("obligations", Json.mkObj [
      ("sourceBinding", toJson "actual accepted source and IR checked"),
      ("sourceRoundTrip", toJson "Lean scalar text theorem"),
      ("targetSemantics", toJson (match profile, target with
        | .compatible, _ => "compatible profile records identity"
        | _, .js | _, .php => "pinned integer helper models and compositional preservation"
        | _, _ => "project-local target models")),
      ("wasmSemantics", toJson "project-local scalar Wasm theorem"),
      ("nativeConformance", toJson "runtime and host assumptions"),
      ("artifactBinding", toJson "source, specification and Wasm bytes recomputed")]),
    ("assumptions", toJson [
      "Verifier built with the supplied specification and pinned Lean toolchain.",
      "The local SHA-256 implementation and input file reads are trusted.",
      "Native toolchains and Wasm engines are outside the checked models.",
      "This unsigned statement establishes no author identity or release certification."])]
  return document.compress ++ "\n"

end Canonical.Certificate
