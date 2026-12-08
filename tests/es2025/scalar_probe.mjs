// Independently authored ES module probes, not generated code.
import assert from "node:assert/strict";
import fs from "node:fs";

const isWord = x => typeof x === "number" && Number.isInteger(x)
  && x >= 0 && x <= 4294967295 && !Object.is(x, -0);
const isBool = x => typeof x === "boolean";
const isUnit = x => x === null;
const bad = [-0, -1, 4294967296, 2**53, NaN, Infinity, -Infinity,
  0.5, true, false, null, undefined, "1", 1n, Symbol("x"),
  new Number(1), { valueOf() { throw Error("must not coerce"); } }];
for (const v of bad) assert.equal(isWord(v), false);
assert.equal(isWord(0), true);
assert.equal(isWord(4294967295), true);
assert.equal(isBool(true), true);
assert.equal(isBool(1), false);
assert.equal(isBool("false"), false);
assert.equal(isUnit(null), true);
assert.equal(isUnit(undefined), false);
// Adversarial semantic examples, including outside-profile probes.
assert.equal((0-1) >>> 0, 4294967295);
assert.equal((0-1) % 4294967296, -1);
assert.equal(4294967295 | 0, -1);
assert.equal(4294967295 + 1, 4294967296);
assert.equal((4294967295 + 1) >>> 0, 0);
assert.equal((4294967295 * 4294967295) >>> 0, 0);
assert.equal(Number((4294967295n * 4294967295n) % 4294967296n), 1);
assert.equal(2**53 + 1, 2**53);
assert.equal("1" + 1, "11");
assert.equal("1" == 1, true);
assert.equal("1" === 1, false);
assert.equal((-1.9) >>> 0, 4294967295);
assert.equal(NaN >>> 0, 0);
assert.equal(Infinity >>> 0, 0);
assert.equal(Object.is((-0) >>> 0, -0), false);
assert.throws(() => 1n >>> 0n, TypeError);
function sample(x) {
  if (x < 10) { const y = (x+1) >>> 0; return (y+y) >>> 0; }
  return (x-1) >>> 0;
}
const pairs = JSON.parse(fs.readFileSync(0, "utf8"));
const out = pairs.map(([x,y]) => {
  assert.ok(isWord(x) && isWord(y));
  const sum = x+y, diff = x-y;
  assert.ok(Number.isSafeInteger(sum) && Number.isSafeInteger(diff));
  assert.equal(Object.is(sum,-0), false);
  assert.equal(Object.is(diff,-0), false);
  const a = sum >>> 0, b = diff >>> 0;
  assert.ok(isWord(a) && isWord(b));
  return [sum,diff,a,b,x===y,x<y,!(x===y),x<y?x:y,sample(x),null];
});
console.log(JSON.stringify(out));
