const eqw = (a,b) => Number(a === b);
const ltw = (a,b) => Number(a < b);
const lit = n => n >>> 0;
const add = (a,b) => (a+b) >>> 0;
const mul = (a,b) => Math.imul(a,b) >>> 0;
export function calc(x,y) {
    return add(y,((ltw(add(mul(x,lit(3)),y),y)) != 0 ? y : add(mul(x,lit(3)),y)));
}
