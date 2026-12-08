import Lean

namespace I2aNamed

def combine (b : Bool) (x y : BitVec 32) : BitVec 32 :=
  let v := if b then x - y else x + y
  v + v

def isSmall (x y : BitVec 32) : Bool :=
  let z := x + y
  !(decide (z.toNat < x.toNat))

def unitValue (x : BitVec 32) : Unit :=
  let _z := x + 1
  ()

def double10 (x : BitVec 32) : BitVec 32 :=
  let v1 := x + x
  let v2 := v1 + v1
  let v3 := v2 + v2
  let v4 := v3 + v3
  let v5 := v4 + v4
  let v6 := v5 + v5
  let v7 := v6 + v6
  let v8 := v7 + v7
  let v9 := v8 + v8
  let v10 := v9 + v9
  v10

def branch10 (b : Bool) (x : BitVec 32) : BitVec 32 :=
  let v1 := x + (if b then 1 else 2)
  let v2 := v1 + (if b then 1 else 2)
  let v3 := v2 + (if b then 1 else 2)
  let v4 := v3 + (if b then 1 else 2)
  let v5 := v4 + (if b then 1 else 2)
  let v6 := v5 + (if b then 1 else 2)
  let v7 := v6 + (if b then 1 else 2)
  let v8 := v7 + (if b then 1 else 2)
  let v9 := v8 + (if b then 1 else 2)
  let v10 := v9 + (if b then 1 else 2)
  v10

def double20 (x : BitVec 32) : BitVec 32 :=
  let v1 := x + x
  let v2 := v1 + v1
  let v3 := v2 + v2
  let v4 := v3 + v3
  let v5 := v4 + v4
  let v6 := v5 + v5
  let v7 := v6 + v6
  let v8 := v7 + v7
  let v9 := v8 + v8
  let v10 := v9 + v9
  let v11 := v10 + v10
  let v12 := v11 + v11
  let v13 := v12 + v12
  let v14 := v13 + v13
  let v15 := v14 + v14
  let v16 := v15 + v15
  let v17 := v16 + v16
  let v18 := v17 + v17
  let v19 := v18 + v18
  let v20 := v19 + v19
  v20

def branch20 (b : Bool) (x : BitVec 32) : BitVec 32 :=
  let v1 := x + (if b then 1 else 2)
  let v2 := v1 + (if b then 1 else 2)
  let v3 := v2 + (if b then 1 else 2)
  let v4 := v3 + (if b then 1 else 2)
  let v5 := v4 + (if b then 1 else 2)
  let v6 := v5 + (if b then 1 else 2)
  let v7 := v6 + (if b then 1 else 2)
  let v8 := v7 + (if b then 1 else 2)
  let v9 := v8 + (if b then 1 else 2)
  let v10 := v9 + (if b then 1 else 2)
  let v11 := v10 + (if b then 1 else 2)
  let v12 := v11 + (if b then 1 else 2)
  let v13 := v12 + (if b then 1 else 2)
  let v14 := v13 + (if b then 1 else 2)
  let v15 := v14 + (if b then 1 else 2)
  let v16 := v15 + (if b then 1 else 2)
  let v17 := v16 + (if b then 1 else 2)
  let v18 := v17 + (if b then 1 else 2)
  let v19 := v18 + (if b then 1 else 2)
  let v20 := v19 + (if b then 1 else 2)
  v20

def double50 (x : BitVec 32) : BitVec 32 :=
  let v1 := x + x
  let v2 := v1 + v1
  let v3 := v2 + v2
  let v4 := v3 + v3
  let v5 := v4 + v4
  let v6 := v5 + v5
  let v7 := v6 + v6
  let v8 := v7 + v7
  let v9 := v8 + v8
  let v10 := v9 + v9
  let v11 := v10 + v10
  let v12 := v11 + v11
  let v13 := v12 + v12
  let v14 := v13 + v13
  let v15 := v14 + v14
  let v16 := v15 + v15
  let v17 := v16 + v16
  let v18 := v17 + v17
  let v19 := v18 + v18
  let v20 := v19 + v19
  let v21 := v20 + v20
  let v22 := v21 + v21
  let v23 := v22 + v22
  let v24 := v23 + v23
  let v25 := v24 + v24
  let v26 := v25 + v25
  let v27 := v26 + v26
  let v28 := v27 + v27
  let v29 := v28 + v28
  let v30 := v29 + v29
  let v31 := v30 + v30
  let v32 := v31 + v31
  let v33 := v32 + v32
  let v34 := v33 + v33
  let v35 := v34 + v34
  let v36 := v35 + v35
  let v37 := v36 + v36
  let v38 := v37 + v37
  let v39 := v38 + v38
  let v40 := v39 + v39
  let v41 := v40 + v40
  let v42 := v41 + v41
  let v43 := v42 + v42
  let v44 := v43 + v43
  let v45 := v44 + v44
  let v46 := v45 + v45
  let v47 := v46 + v46
  let v48 := v47 + v47
  let v49 := v48 + v48
  let v50 := v49 + v49
  v50

def branch50 (b : Bool) (x : BitVec 32) : BitVec 32 :=
  let v1 := x + (if b then 1 else 2)
  let v2 := v1 + (if b then 1 else 2)
  let v3 := v2 + (if b then 1 else 2)
  let v4 := v3 + (if b then 1 else 2)
  let v5 := v4 + (if b then 1 else 2)
  let v6 := v5 + (if b then 1 else 2)
  let v7 := v6 + (if b then 1 else 2)
  let v8 := v7 + (if b then 1 else 2)
  let v9 := v8 + (if b then 1 else 2)
  let v10 := v9 + (if b then 1 else 2)
  let v11 := v10 + (if b then 1 else 2)
  let v12 := v11 + (if b then 1 else 2)
  let v13 := v12 + (if b then 1 else 2)
  let v14 := v13 + (if b then 1 else 2)
  let v15 := v14 + (if b then 1 else 2)
  let v16 := v15 + (if b then 1 else 2)
  let v17 := v16 + (if b then 1 else 2)
  let v18 := v17 + (if b then 1 else 2)
  let v19 := v18 + (if b then 1 else 2)
  let v20 := v19 + (if b then 1 else 2)
  let v21 := v20 + (if b then 1 else 2)
  let v22 := v21 + (if b then 1 else 2)
  let v23 := v22 + (if b then 1 else 2)
  let v24 := v23 + (if b then 1 else 2)
  let v25 := v24 + (if b then 1 else 2)
  let v26 := v25 + (if b then 1 else 2)
  let v27 := v26 + (if b then 1 else 2)
  let v28 := v27 + (if b then 1 else 2)
  let v29 := v28 + (if b then 1 else 2)
  let v30 := v29 + (if b then 1 else 2)
  let v31 := v30 + (if b then 1 else 2)
  let v32 := v31 + (if b then 1 else 2)
  let v33 := v32 + (if b then 1 else 2)
  let v34 := v33 + (if b then 1 else 2)
  let v35 := v34 + (if b then 1 else 2)
  let v36 := v35 + (if b then 1 else 2)
  let v37 := v36 + (if b then 1 else 2)
  let v38 := v37 + (if b then 1 else 2)
  let v39 := v38 + (if b then 1 else 2)
  let v40 := v39 + (if b then 1 else 2)
  let v41 := v40 + (if b then 1 else 2)
  let v42 := v41 + (if b then 1 else 2)
  let v43 := v42 + (if b then 1 else 2)
  let v44 := v43 + (if b then 1 else 2)
  let v45 := v44 + (if b then 1 else 2)
  let v46 := v45 + (if b then 1 else 2)
  let v47 := v46 + (if b then 1 else 2)
  let v48 := v47 + (if b then 1 else 2)
  let v49 := v48 + (if b then 1 else 2)
  let v50 := v49 + (if b then 1 else 2)
  v50

def double100 (x : BitVec 32) : BitVec 32 :=
  let v1 := x + x
  let v2 := v1 + v1
  let v3 := v2 + v2
  let v4 := v3 + v3
  let v5 := v4 + v4
  let v6 := v5 + v5
  let v7 := v6 + v6
  let v8 := v7 + v7
  let v9 := v8 + v8
  let v10 := v9 + v9
  let v11 := v10 + v10
  let v12 := v11 + v11
  let v13 := v12 + v12
  let v14 := v13 + v13
  let v15 := v14 + v14
  let v16 := v15 + v15
  let v17 := v16 + v16
  let v18 := v17 + v17
  let v19 := v18 + v18
  let v20 := v19 + v19
  let v21 := v20 + v20
  let v22 := v21 + v21
  let v23 := v22 + v22
  let v24 := v23 + v23
  let v25 := v24 + v24
  let v26 := v25 + v25
  let v27 := v26 + v26
  let v28 := v27 + v27
  let v29 := v28 + v28
  let v30 := v29 + v29
  let v31 := v30 + v30
  let v32 := v31 + v31
  let v33 := v32 + v32
  let v34 := v33 + v33
  let v35 := v34 + v34
  let v36 := v35 + v35
  let v37 := v36 + v36
  let v38 := v37 + v37
  let v39 := v38 + v38
  let v40 := v39 + v39
  let v41 := v40 + v40
  let v42 := v41 + v41
  let v43 := v42 + v42
  let v44 := v43 + v43
  let v45 := v44 + v44
  let v46 := v45 + v45
  let v47 := v46 + v46
  let v48 := v47 + v47
  let v49 := v48 + v48
  let v50 := v49 + v49
  let v51 := v50 + v50
  let v52 := v51 + v51
  let v53 := v52 + v52
  let v54 := v53 + v53
  let v55 := v54 + v54
  let v56 := v55 + v55
  let v57 := v56 + v56
  let v58 := v57 + v57
  let v59 := v58 + v58
  let v60 := v59 + v59
  let v61 := v60 + v60
  let v62 := v61 + v61
  let v63 := v62 + v62
  let v64 := v63 + v63
  let v65 := v64 + v64
  let v66 := v65 + v65
  let v67 := v66 + v66
  let v68 := v67 + v67
  let v69 := v68 + v68
  let v70 := v69 + v69
  let v71 := v70 + v70
  let v72 := v71 + v71
  let v73 := v72 + v72
  let v74 := v73 + v73
  let v75 := v74 + v74
  let v76 := v75 + v75
  let v77 := v76 + v76
  let v78 := v77 + v77
  let v79 := v78 + v78
  let v80 := v79 + v79
  let v81 := v80 + v80
  let v82 := v81 + v81
  let v83 := v82 + v82
  let v84 := v83 + v83
  let v85 := v84 + v84
  let v86 := v85 + v85
  let v87 := v86 + v86
  let v88 := v87 + v87
  let v89 := v88 + v88
  let v90 := v89 + v89
  let v91 := v90 + v90
  let v92 := v91 + v91
  let v93 := v92 + v92
  let v94 := v93 + v93
  let v95 := v94 + v94
  let v96 := v95 + v95
  let v97 := v96 + v96
  let v98 := v97 + v97
  let v99 := v98 + v98
  let v100 := v99 + v99
  v100

def branch100 (b : Bool) (x : BitVec 32) : BitVec 32 :=
  let v1 := x + (if b then 1 else 2)
  let v2 := v1 + (if b then 1 else 2)
  let v3 := v2 + (if b then 1 else 2)
  let v4 := v3 + (if b then 1 else 2)
  let v5 := v4 + (if b then 1 else 2)
  let v6 := v5 + (if b then 1 else 2)
  let v7 := v6 + (if b then 1 else 2)
  let v8 := v7 + (if b then 1 else 2)
  let v9 := v8 + (if b then 1 else 2)
  let v10 := v9 + (if b then 1 else 2)
  let v11 := v10 + (if b then 1 else 2)
  let v12 := v11 + (if b then 1 else 2)
  let v13 := v12 + (if b then 1 else 2)
  let v14 := v13 + (if b then 1 else 2)
  let v15 := v14 + (if b then 1 else 2)
  let v16 := v15 + (if b then 1 else 2)
  let v17 := v16 + (if b then 1 else 2)
  let v18 := v17 + (if b then 1 else 2)
  let v19 := v18 + (if b then 1 else 2)
  let v20 := v19 + (if b then 1 else 2)
  let v21 := v20 + (if b then 1 else 2)
  let v22 := v21 + (if b then 1 else 2)
  let v23 := v22 + (if b then 1 else 2)
  let v24 := v23 + (if b then 1 else 2)
  let v25 := v24 + (if b then 1 else 2)
  let v26 := v25 + (if b then 1 else 2)
  let v27 := v26 + (if b then 1 else 2)
  let v28 := v27 + (if b then 1 else 2)
  let v29 := v28 + (if b then 1 else 2)
  let v30 := v29 + (if b then 1 else 2)
  let v31 := v30 + (if b then 1 else 2)
  let v32 := v31 + (if b then 1 else 2)
  let v33 := v32 + (if b then 1 else 2)
  let v34 := v33 + (if b then 1 else 2)
  let v35 := v34 + (if b then 1 else 2)
  let v36 := v35 + (if b then 1 else 2)
  let v37 := v36 + (if b then 1 else 2)
  let v38 := v37 + (if b then 1 else 2)
  let v39 := v38 + (if b then 1 else 2)
  let v40 := v39 + (if b then 1 else 2)
  let v41 := v40 + (if b then 1 else 2)
  let v42 := v41 + (if b then 1 else 2)
  let v43 := v42 + (if b then 1 else 2)
  let v44 := v43 + (if b then 1 else 2)
  let v45 := v44 + (if b then 1 else 2)
  let v46 := v45 + (if b then 1 else 2)
  let v47 := v46 + (if b then 1 else 2)
  let v48 := v47 + (if b then 1 else 2)
  let v49 := v48 + (if b then 1 else 2)
  let v50 := v49 + (if b then 1 else 2)
  let v51 := v50 + (if b then 1 else 2)
  let v52 := v51 + (if b then 1 else 2)
  let v53 := v52 + (if b then 1 else 2)
  let v54 := v53 + (if b then 1 else 2)
  let v55 := v54 + (if b then 1 else 2)
  let v56 := v55 + (if b then 1 else 2)
  let v57 := v56 + (if b then 1 else 2)
  let v58 := v57 + (if b then 1 else 2)
  let v59 := v58 + (if b then 1 else 2)
  let v60 := v59 + (if b then 1 else 2)
  let v61 := v60 + (if b then 1 else 2)
  let v62 := v61 + (if b then 1 else 2)
  let v63 := v62 + (if b then 1 else 2)
  let v64 := v63 + (if b then 1 else 2)
  let v65 := v64 + (if b then 1 else 2)
  let v66 := v65 + (if b then 1 else 2)
  let v67 := v66 + (if b then 1 else 2)
  let v68 := v67 + (if b then 1 else 2)
  let v69 := v68 + (if b then 1 else 2)
  let v70 := v69 + (if b then 1 else 2)
  let v71 := v70 + (if b then 1 else 2)
  let v72 := v71 + (if b then 1 else 2)
  let v73 := v72 + (if b then 1 else 2)
  let v74 := v73 + (if b then 1 else 2)
  let v75 := v74 + (if b then 1 else 2)
  let v76 := v75 + (if b then 1 else 2)
  let v77 := v76 + (if b then 1 else 2)
  let v78 := v77 + (if b then 1 else 2)
  let v79 := v78 + (if b then 1 else 2)
  let v80 := v79 + (if b then 1 else 2)
  let v81 := v80 + (if b then 1 else 2)
  let v82 := v81 + (if b then 1 else 2)
  let v83 := v82 + (if b then 1 else 2)
  let v84 := v83 + (if b then 1 else 2)
  let v85 := v84 + (if b then 1 else 2)
  let v86 := v85 + (if b then 1 else 2)
  let v87 := v86 + (if b then 1 else 2)
  let v88 := v87 + (if b then 1 else 2)
  let v89 := v88 + (if b then 1 else 2)
  let v90 := v89 + (if b then 1 else 2)
  let v91 := v90 + (if b then 1 else 2)
  let v92 := v91 + (if b then 1 else 2)
  let v93 := v92 + (if b then 1 else 2)
  let v94 := v93 + (if b then 1 else 2)
  let v95 := v94 + (if b then 1 else 2)
  let v96 := v95 + (if b then 1 else 2)
  let v97 := v96 + (if b then 1 else 2)
  let v98 := v97 + (if b then 1 else 2)
  let v99 := v98 + (if b then 1 else 2)
  let v100 := v99 + (if b then 1 else 2)
  v100

-- Fresh scope/branch cases, no new operators.
def shadowing (x : BitVec 32) : BitVec 32 :=
  let y := x + 1
  let x := y - 2
  y - x

def nestedRhs (x y : BitVec 32) : BitVec 32 :=
  let z := (let x := x + 7; x - y)
  z + x

def joinAfter (b : Bool) (x y : BitVec 32) : BitVec 32 :=
  let z := if b then x else y
  z - x

def joinInArm (b : Bool) (x y : BitVec 32) : BitVec 32 :=
  let z := if b then (let a := x - y; a + a) else (let a := y - x; a + a)
  z + 7

def boolJoin (b : Bool) (x y : BitVec 32) : Bool :=
  let z := if b then decide (x = y) else decide (x.toNat < y.toNat)
  !z

def unitJoin (b : Bool) (x : BitVec 32) : Unit :=
  let z := if b then (let _v := x + 1; ()) else ()
  z

def repeated (x y : BitVec 32) : BitVec 32 :=
  let a := x - y
  let b := a + a
  b + a

def separated (b : Bool) (x y : BitVec 32) : BitVec 32 :=
  let a := if b then x else y
  let c := if b then y else x
  a - c

def mixedScope (u : Unit) (b : Bool) (x y : BitVec 32) : BitVec 32 :=
  let _v := u
  let z := if b then x + y else x - y
  z + x

end I2aNamed
