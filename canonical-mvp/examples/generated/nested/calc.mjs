const lit = n => n >>> 0;
const add = (a,b) => (a+b) >>> 0;
const mul = (a,b) => Math.imul(a,b) >>> 0;
export function calc(x,y) {
    return mul(add(x,y),add(x,lit(4294967295)));
}
