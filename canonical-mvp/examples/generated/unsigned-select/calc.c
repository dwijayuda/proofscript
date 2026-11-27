#include <stdint.h>
static uint32_t eqw(uint32_t a,uint32_t b) { return a == b; }
static uint32_t ltw(uint32_t a,uint32_t b) { return a < b; }
static uint32_t lit(uint32_t n) { return n; }
static uint32_t add(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a+b); }
static uint32_t mul(uint32_t a,uint32_t b) { return (uint32_t)((uint64_t)a*b); }
uint32_t calc(uint32_t x,uint32_t y) {
    return ((ltw(x,y)) != 0 ? ((eqw(x,lit(0))) != 0 ? lit(0) : add(y,lit(4294967295))) : mul(x,lit(2)));
}
