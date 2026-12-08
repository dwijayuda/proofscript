/* Handwritten independent normative-semantics probes, not generated output. */
#include <stdint.h>
#include <inttypes.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
_Static_assert(CHAR_BIT == 8 && INT_MAX == 2147483647 && INT_MIN == (-2147483647-1), "requires 32-bit int");
_Static_assert(UINT_MAX == UINT32_MAX, "requires 32-bit unsigned int");
_Static_assert(_Generic((uint32_t)0, unsigned int: 1, default: 0), "uint32_t must be unsigned int");
_Static_assert(_Generic((uint64_t)0, unsigned long: 1, unsigned long long: 1, default: 0), "uint64_t higher rank");
_Static_assert(UINT64_MAX == UINT64_C(18446744073709551615), "requires exact uint64_t");
_Static_assert(_Generic((uint32_t)0 + (uint32_t)0, unsigned int: 1, default: 0), "unsigned add type");
_Static_assert(_Generic((_Bool)1 + (_Bool)0, int: 1, default: 0), "bool promotion");
_Static_assert(_Generic((uint32_t)1 < (uint32_t)2, int: 1, default: 0), "comparison type");
_Static_assert(_Generic(!(_Bool)1, int: 1, default: 0), "not type");
_Static_assert(_Generic((_Bool)1 ? (_Bool)1 : (_Bool)0, int: 1, default: 0), "conditional promotion");
static uint32_t body(uint32_t x) {
    if (x) {
        const uint32_t y = x + UINT32_C(1);
        return y - UINT32_C(1);
    } else { return UINT32_C(7); }
}
int main(void) {
    uint32_t x, y;
    while (scanf("%" SCNu32 " %" SCNu32, &x, &y) == 2) {
        uint64_t a = (uint64_t)x, b = (uint64_t)y;
        printf("%" PRIu32 " %" PRIu32 " %" PRIu32 " %" PRIu64 " %" PRIu64 " %d %d %d %d %" PRIu32 " %" PRIu32 "\n",
            x+y, x-y, (uint32_t)(a+b), a+b, a-b,
            x==y, x<y, !x, (_Bool)x, body(x),
            (uint32_t)UINT64_C(4294967296));
    }
    if (ferror(stdin)) return EXIT_FAILURE;
    return EXIT_SUCCESS;
}
