import ProofScript.Admission
import Sources
open Lean Meta Elab Command ProofScript.Admission
set_option maxRecDepth 100000
set_option maxHeartbeats 4000000

run_cmd liftTermElabM do
  let positives := [`zero,`high,`truth,`falsehood,`done,`identity,`subtract,`add,
    `negate,`equal,`below,`select,`nested,`viaHelper,`mixed,`unitInput]
  let mut covered : List Name := []
  for n in positives do
    let full := `I1bSources ++ n
    let cert := `I1bCertificates ++ n
    let a ← publish `I1bSources full cert
    covered := a.constructors ++ covered
    logInfo m!"I1B_ACCEPT {full} certificate={cert} signature={repr a.signature} result={repr a.result} constructors={a.constructors} helpers={a.helpers} closure={a.deps.length}"
    logInfo m!"I1B_STMT {cert}: {a.statement}"
    logInfo m!"I1B_PACKED {cert}: {a.packedStatement}"
    logInfo m!"I1B_DEPS {full}: {a.deps}"
  let expected := [``ProofScript.Core.Term.var,``ProofScript.Core.Term.boolean,
    ``ProofScript.Core.Term.word,``ProofScript.Core.Term.unit,``ProofScript.Core.Term.bind,
    ``ProofScript.Core.Term.branch,``ProofScript.Core.Term.bnot,``ProofScript.Core.Term.add,
    ``ProofScript.Core.Term.sub,``ProofScript.Core.Term.eqWord,``ProofScript.Core.Term.ult]
  unless expected.all covered.contains do throwError "I1B_MISSING_CONSTRUCTORS {covered}"
  logInfo m!"I1B_COVERAGE {expected.length}/{expected.length}"
  for (n,code) in [(`badNat,"PS_TYPE"),(`badInt,"PS_TYPE"),(`badMul,"PS_UNSUPPORTED"),
      (`badDiv,"PS_UNSUPPORTED"),(`badHigher,"PS_TYPE"),(`badPair,"PS_TYPE"),
      (`badLoop,"PS_UNSUPPORTED"),(`badProp,"PS_TYPE"),(`badAxiom,"PS_AXIOM"),
      (`badOpaque,"PS_NOT_DEFINITION"),(`badUnsafe,"PS_UNSAFE"),
      (`badExtern,"PS_EXTERNAL"),(`badPoly,"PS_TYPE"),(`badLarge,"PS_LITERAL_RANGE"),
      (`badDead,"PS_UNSUPPORTED"),(`badRec,"PS_TYPE"),
      (`badInstance,"PS_INSTANCE"),(`badExternHelper,"PS_EXTERNAL"),
      (`badProof,"PS_AXIOM"),(`badAlias,"PS_DEPENDENCY"),(`badIgnored,"PS_UNSUPPORTED"),(`badImplementation,"PS_EXTERNAL"),(`explosion9,"PS_NODE_LIMIT")] do
    let full := `I1bSources ++ n
    let cert := `I1bRejected ++ n
    let err ← try
      discard <| publish `I1bSources full cert
      pure none
    catch ex => pure (some (← ex.toMessageData.toString))
    match err with
    | some msg =>
      unless (msg.splitOn code).length > 1 do throwError "Wrong refusal {full}: {msg}"
      unless !(← getEnv).contains cert && !(← getEnv).contains (cert ++ `packed) do throwError "Rejected certificate exists"
      logInfo m!"I1B_REJECT {full}: {msg}"
    | none => throwError "Unexpected acceptance {full}"
  logInfo "I1B_POSITIVES 16 I1B_NEGATIVES 23"
