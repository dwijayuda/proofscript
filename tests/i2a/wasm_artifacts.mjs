import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const load = async name => {
  const bytes = readFileSync('i2a-evidence/' + name + '.wasm');
  assert(WebAssembly.validate(bytes), name);
  assert(!WebAssembly.validate(Buffer.concat([bytes, Buffer.from([0])])), 'trailing byte');
  const { instance } = await WebAssembly.instantiate(bytes, {});
  return instance.exports.ps_run;
};
const calc = await load('calc');
const unit = await load('unit');
const towers = await Promise.all([10,20,50,100].map(async n => [n, await load('double'+n), await load('branch'+n)]));
assert.equal(calc.length, 3);
assert.equal(unit.length, 1);
for (const [,f,b] of towers) { assert.equal(f.length, 1); assert.equal(b.length, 2); }
const edges = [0,1,2,3,2147483647,2147483648,4294967294,4294967295];
let count = 0;
for (const x of edges) {
  assert.equal(unit(x), undefined);
  count++;
  for (const [n,f,b] of towers) {
    assert.equal(f(x) >>> 0, Number(BigInt.asUintN(32, BigInt(x) << BigInt(n))));
    count++;
    for (const v of [0,1]) {
      assert.equal(b(v,x) >>> 0, Number(BigInt.asUintN(32, BigInt(x) + BigInt(n*(v?1:2)))));
      count++;
    }
  }
  for (const y of edges) for (const b of [0,1]) {
    const expected = Number(BigInt.asUintN(32, (b ? BigInt(x)-BigInt(y) : BigInt(x)+BigInt(y))+7n));
    assert.equal(calc(b,x,y) >>> 0,expected);
    count++;
  }
}
console.log('I2A_WASM_NATIVE_FIXTURES_PASS', count, 'observations');
