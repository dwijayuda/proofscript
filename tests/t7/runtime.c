/* Harness only; compiled functions are the exact replay-checked files. */
#include <stdint.h>
#include <stdio.h>
#include <inttypes.h>
extern uint32_t ps_inc(uint32_t);
extern uint32_t ps_update(uint32_t,uint32_t);
extern _Bool ps_below(uint32_t,uint32_t);
extern _Bool ps_allowed(_Bool,uint32_t,uint32_t);
extern uint32_t ps_unit(uint32_t,uint32_t);
extern uint32_t ps_nested(uint32_t,uint32_t);
int main(void){
 uint32_t x,y;
 while(scanf("%" SCNu32 " %" SCNu32,&x,&y)==2){
  printf("%" PRIu32 " %" PRIu32 " %u %u %u %" PRIu32 " %" PRIu32 "\n",
    ps_inc(x),ps_update(x,y),(unsigned)ps_below(x,y),(unsigned)ps_allowed(1,x,y),
    (unsigned)ps_allowed(0,x,y),ps_unit(0,x),ps_nested(x,y));
 }
 return 0;
}
