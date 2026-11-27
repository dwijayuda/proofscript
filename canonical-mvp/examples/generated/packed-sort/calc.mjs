const eqw = (a,b) => Number(a === b);
const ltw = (a,b) => Number(a < b);
const lit = n => n >>> 0;
const add = (a,b) => (a+b) >>> 0;
const mul = (a,b) => Math.imul(a,b) >>> 0;
export function calc(x,y) {
    return ((ltw(x,y)) != 0 ? add(x,mul(y,lit(65536))) : add(y,mul(x,lit(65536))));
}
