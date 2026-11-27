const eqw = (a,b) => Number(a === b);
const ltw = (a,b) => Number(a < b);
const lit = n => n >>> 0;
const add = (a,b) => (a+b) >>> 0;
const mul = (a,b) => Math.imul(a,b) >>> 0;
export function calc(x,y) {
    return ((eqw(x,lit(0))) != 0 ? 0 : ((ltw(y,x)) != 0 ? 0 : 1));
}
