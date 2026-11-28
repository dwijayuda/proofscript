import Canonical.Certified

def scaled (x y : UInt32) : UInt32 :=
  let value := x * 17
  UInt32.add value y
