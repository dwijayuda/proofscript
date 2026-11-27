import Canonical.Extract

def scaled (x y : UInt32) : UInt32 :=
  let value := x * 17
  UInt32.add value y

#proofscript_extract scaled as extractedCorrect

#print axioms extractedCorrect
#check extractedCorrect
