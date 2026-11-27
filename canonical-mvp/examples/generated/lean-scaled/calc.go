package calc

func lit(n uint32) uint32 { return n }
func add(a,b uint32) uint32 { return a+b }
func mul(a,b uint32) uint32 { return a*b }
func Calc(x,y uint32) uint32 {
    return add(mul(x,lit(17)),y)
}
