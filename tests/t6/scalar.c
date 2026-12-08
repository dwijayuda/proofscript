/* Hand-authored runtime counterparts, NOT output of a certified printer. */
#include <assert.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <limits.h>
_Static_assert(UINT_MAX == UINT32_MAX && INT_MAX == INT32_MAX, "C11 ABI");
static uint32_t inc(uint32_t x) { return x + UINT32_C(1); }
static bool below(uint32_t x, uint32_t y) { return x < y; }
static uint32_t update(uint32_t x, uint32_t y) {
    if (below(x,y)) { uint32_t z = inc(x); return z + z; }
    return x - UINT32_C(1);
}
static bool allowed(bool b, uint32_t x, uint32_t y) { if (b) return below(x,y); return false; }
static uint32_t nested(uint32_t x, uint32_t y) {
    if (!(x == y)) return (x-y) + (UINT32_C(2)+x);
    return UINT32_C(7) + (UINT32_C(2)+x);
}
static uint32_t unit_term(uint32_t x, uint32_t y) {
    if (x < y) { (void)(x+UINT32_C(1)); return 0; }
    return 0;
}
static uint32_t unit_input(uint32_t u) { assert(u == 0); return u; }
int main(void) {
    uint32_t a,b;
    while (scanf("%" SCNu32 " %" SCNu32, &a, &b) == 2) {
        printf("%" PRIu32 " %" PRIu32 " %u %u %u %" PRIu32 " %" PRIu32 " %" PRIu32 "\n",
          inc(a), update(a,b), (unsigned)below(a,b), (unsigned)allowed(true,a,b),
          (unsigned)allowed(false,a,b), nested(a,b), unit_term(a,b), unit_input(0));
    }
    return 0;
}
