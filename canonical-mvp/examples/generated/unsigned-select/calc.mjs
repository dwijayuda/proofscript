const eqw = (a,b) => Number(a === b);
const ltw = (a,b) => Number(a < b);
const lit = n => n >>> 0;
const add = (a,b) => (a+b) >>> 0;
const mul = (a,b) => Math.imul(a,b) >>> 0;
export function calc(x,y) {
    return ((ltw(x,y)) != 0 ? ((eqw(x,lit(0))) != 0 ? lit(0) : add(y,lit(4294967295))) : mul(x,lit(2)));
}
