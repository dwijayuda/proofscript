const eqw = (a: number,b: number): number => Number(a === b);
const ltw = (a: number,b: number): number => Number(a < b);
const lit = (n: number): number => n >>> 0;
const add = (a: number,b: number): number => (a+b) >>> 0;
const mul = (a: number,b: number): number => Math.imul(a,b) >>> 0;
export function calc(x: number,y: number): number {
    return ((ltw(x,y)) != 0 ? ((eqw(x,lit(0))) != 0 ? lit(0) : add(y,lit(4294967295))) : mul(x,lit(2)));
}
