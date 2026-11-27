package calc

func eqw(a,b uint32) uint32 { if a == b { return 1 }; return 0 }
func ltw(a,b uint32) uint32 { if a < b { return 1 }; return 0 }
func lit(n uint32) uint32 { return n }
func add(a,b uint32) uint32 { return a+b }
func mul(a,b uint32) uint32 { return a*b }
func Calc(x,y uint32) uint32 {
    return add(add(add(add(lit(0),(func() uint32 { if eqw(lit(0),lit(0)) != 0 { return x }; return (func() uint32 { if eqw(lit(0),lit(1)) != 0 { return y }; return lit(0) })() })()),(func() uint32 { if eqw(lit(1),lit(0)) != 0 { return x }; return (func() uint32 { if eqw(lit(1),lit(1)) != 0 { return y }; return lit(0) })() })()),(func() uint32 { if eqw(lit(2),lit(0)) != 0 { return x }; return (func() uint32 { if eqw(lit(2),lit(1)) != 0 { return y }; return lit(0) })() })()),(func() uint32 { if eqw(lit(3),lit(0)) != 0 { return x }; return (func() uint32 { if eqw(lit(3),lit(1)) != 0 { return y }; return lit(0) })() })())
}
