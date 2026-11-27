#include <stdint.h>
static uint32_t eqw(uint32_t a,uint32_t b) { return a == b; }
static uint32_t ltw(uint32_t a,uint32_t b) { return a < b; }
static uint32_t lit(uint32_t n) { return n; }
static uint32_t add(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a+b); }
static uint32_t mul(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a*b); }
uint32_t calc(uint32_t x,uint32_t y) {
    return add(add(add(add(lit(0),((eqw(lit(0),lit(0))) != 0 ? x : ((eqw(lit(0),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(1),lit(0))) != 0 ? x : ((eqw(lit(1),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(2),lit(0))) != 0 ? x : ((eqw(lit(2),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(3),lit(0))) != 0 ? x : ((eqw(lit(3),lit(1))) != 0 ? y : lit(0))));
}
