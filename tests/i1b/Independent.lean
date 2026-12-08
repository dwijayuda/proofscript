import AdmissionTests
import ProofScript.AdmissionContract
open ProofScript.Core ProofScript.Admission

-- Reviewed statements are independent of the extractor; wrong argument order
-- or helper replacement cannot satisfy these tests by generating a new goal.
example (x y : Word) :
    eval (.sub (.var .here) (.var (.there .here))) (env2 x y) =
      I1bSources.subtract x y := I1bCertificates.subtract x y

example (x y : Word) :
    eval (.add (.sub (.var (.there .here)) (.var .here)) (.word 3)) (env2 x y) =
      I1bSources.viaHelper x y := I1bCertificates.viaHelper x y

example (x y : Word) :
    eval (.bind (.sub (.var .here) (.var (.there .here)))
      (.bind (.add (.var (.there (.there .here))) (.word 7))
        (.sub (.var (.there .here)) (.var .here)))) (env2 x y) =
      I1bSources.nested x y := I1bCertificates.nested x y

example : Corresponds (fun p : Args [.word,.word] => I1bSources.subtract p.1 p.2.1)
    (encode [.word,.word]) (.sub (.var .here) (.var (.there .here))) :=
  I1bCertificates.subtract.packed

example : ¬ Corresponds
    (fun p : Args [.word,.word] => I1bSources.subtract p.1 p.2.1)
    (encode [.word,.word]) (.sub (.var (.there .here)) (.var .here)) := by
  intro h
  have bad := h (0,1,())
  exact (by decide : (1 : Word) ≠ 4294967295) bad

example : ¬ Corresponds
    (fun p : Args [.word,.word] => I1bSources.viaHelper p.1 p.2.1)
    (encode [.word,.word]) (.add (.sub (.var .here) (.var (.there .here))) (.word 3)) := by
  intro h
  have bad := h (0,1,())
  exact (by decide : (2 : Word) ≠ 4) bad

-- Independent structural audit of every generated theorem, not merely proof
-- validity: inspect the original constant at RHS and ordered source binders.
open Lean Meta Elab Command in
run_cmd liftTermElabM do
  for n in [`zero,`high,`truth,`falsehood,`done,`identity,`subtract,`add,
    `negate,`equal,`below,`select,`nested,`viaHelper,`mixed,`unitInput] do
    let original := `I1bSources ++ n
    let cert := `I1bCertificates ++ n
    let orig ← getConstInfo original
    let ci ← getConstInfo cert
    let code ← forallTelescope orig.type fun os _ => do
      forallTelescope ci.type fun xs body => do
        unless xs.size == os.size do throwError "INDEPENDENT_ARITY {cert}"
        let a := body.getAppArgs
        unless body.getAppFn.constName? == some ``Eq && a.size == 3 do
          throwError "INDEPENDENT_NOT_EQ {cert}"
        let rhs := a[2]!
        unless rhs.getAppFn.constName? == some original && rhs.getAppArgs == xs do
          throwError "INDEPENDENT_SOURCE_ORDER {cert}"
        let lhs := a[1]!
        unless lhs.getAppFn.constName? == some ``ProofScript.Core.eval do
          throwError "INDEPENDENT_CORE_EVAL {cert}"
        let mut enc := lhs.getAppArgs.back!
        for x in xs do
          let ea := enc.getAppArgs
          unless enc.getAppFn.constName? == some ``Env.cons && ea.size == 4 && ea[2]! == x do
            throwError "INDEPENDENT_ENCODER_ORDER {cert}"
          enc := ea[3]!
        unless enc == mkConst ``Env.nil do throwError "INDEPENDENT_ENCODER_TAIL {cert}"
        return lhs.getAppArgs[lhs.getAppArgs.size-2]!
    let pi ← getConstInfo (cert ++ `packed)
    unless pi.type.getAppFn.constName? == some ``Corresponds do
      throwError "INDEPENDENT_PACKED {cert}"
    let pa := pi.type.getAppArgs
    let fn := pa[pa.size-3]!
    let encoder := pa[pa.size-2]!
    unless pa.back! == code && encoder.getAppFn.constName? == some ``encode do
      throwError "INDEPENDENT_PACKED_CODE {cert}"
    lambdaTelescope fn fun ps rhs => do
      unless ps.size == 1 && rhs.getAppFn.constName? == some original do
        throwError "INDEPENDENT_PACKED_SOURCE {cert}"
      let mut p := ps[0]!
      for a in rhs.getAppArgs do
        let expected ← mkAppM ``Prod.fst #[p]
        unless a == expected do throwError "INDEPENDENT_PACKED_ORDER {cert}"
        p ← mkAppM ``Prod.snd #[p]
      unless ← isDefEq (← inferType p) (mkConst ``Unit) do
        throwError "INDEPENDENT_PACKED_TAIL {cert}"
    for name in [cert,cert ++ `packed] do
      for ax in ← collectAxioms name do
        unless [`propext,`Classical.choice,`Quot.sound].contains ax do
          throwError "INDEPENDENT_AXIOM {name}: {ax}"
    logInfo m!"I1B_INDEPENDENT {cert} and packed: source order, encoder, axiom policy"
  logInfo "I1B_INDEPENDENT_PASS 32 certificates"

