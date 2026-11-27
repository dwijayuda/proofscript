package calc

func eqw(a,b uint32) uint32 { if a == b { return 1 }; return 0 }
func ltw(a,b uint32) uint32 { if a < b { return 1 }; return 0 }
func lit(n uint32) uint32 { return n }
func add(a,b uint32) uint32 { return a+b }
func mul(a,b uint32) uint32 { return a*b }
func Calc(x,y uint32) uint32 {
    return add(y,(func() uint32 { if ltw(add(mul(x,lit(3)),y),y) != 0 { return y }; return add(mul(x,lit(3)),y) })())
}
