const eqw = (a,b) => Number(a === b);
const ltw = (a,b) => Number(a < b);
const lit = n => n >>> 0;
const add = (a,b) => (a+b) >>> 0;
const mul = (a,b) => Math.imul(a,b) >>> 0;
export function calc(x,y) {
    return add(add(add(add(lit(0),((eqw(lit(0),lit(0))) != 0 ? x : ((eqw(lit(0),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(1),lit(0))) != 0 ? x : ((eqw(lit(1),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(2),lit(0))) != 0 ? x : ((eqw(lit(2),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(3),lit(0))) != 0 ? x : ((eqw(lit(3),lit(1))) != 0 ? y : lit(0))));
}
