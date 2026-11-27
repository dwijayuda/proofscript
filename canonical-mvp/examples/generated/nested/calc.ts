const lit = (n: number): number => n >>> 0;
const add = (a: number,b: number): number => (a+b) >>> 0;
const mul = (a: number,b: number): number => Math.imul(a,b) >>> 0;
export function calc(x: number,y: number): number {
    return mul(add(x,y),add(x,lit(4294967295)));
}
