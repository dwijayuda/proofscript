import assert from 'node:assert/strict';
const load = async name => (await import('../../i2a-evidence/' + name + '.mjs')).ps_run;
const calc = await load('calc');
const unit = await load('unit');
const ns = [10,20,50,100];
const towers = await Promise.all(ns.map(async n => [n,await load('double'+n),await load('branch'+n)]));
const edges = [0,1,2,3,2147483647,2147483648,4294967294,4294967295];
const u32 = x => Number(BigInt.asUintN(32,x));
let count = 0;
for (const x of edges) {
  assert.equal(unit(x),null); count++;
  for (const [n,d,b] of towers) {
    assert.equal(d(x),u32(BigInt(x)<<BigInt(n))); count++;
    for (const v of [false,true]) {
      assert.equal(b(v,x),u32(BigInt(x)+BigInt(n*(v?1:2)))); count++;
    }
  }
  for (const y of edges) for (const b of [false,true]) {
    assert.equal(calc(b,x,y),u32((b?BigInt(x)-BigInt(y):BigInt(x)+BigInt(y))+7n)); count++;
  }
}
console.log('I2A_JS_NATIVE_FIXTURES_PASS',count,'observations');
