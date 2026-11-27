const eqw = (a: number,b: number): number => Number(a === b);
const ltw = (a: number,b: number): number => Number(a < b);
const lit = (n: number): number => n >>> 0;
const add = (a: number,b: number): number => (a+b) >>> 0;
const mul = (a: number,b: number): number => Math.imul(a,b) >>> 0;
export function calc(x: number,y: number): number {
    return add(add(add(add(lit(0),((eqw(lit(0),lit(0))) != 0 ? x : ((eqw(lit(0),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(1),lit(0))) != 0 ? x : ((eqw(lit(1),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(2),lit(0))) != 0 ? x : ((eqw(lit(2),lit(1))) != 0 ? y : lit(0)))),((eqw(lit(3),lit(0))) != 0 ? x : ((eqw(lit(3),lit(1))) != 0 ? y : lit(0))));
}
