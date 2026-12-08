import fs from 'node:fs/promises';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

const [bundles, input, target] = process.argv.slice(2);
if (!['js', 'wasm'].includes(target)) throw new Error('target');
const { rules, scenarios } = JSON.parse(await fs.readFile(input, 'utf8'));
const call = {};
for (const {name,sig,ret} of rules) {
  const folder = path.join(bundles,name);
  const raw = target === 'js'
    ? (await import(pathToFileURL(path.join(folder,'artifact.mjs')))).ps_run
    : (await WebAssembly.instantiate(await fs.readFile(path.join(folder,'artifact.wasm')))).instance.exports.ps_run;
  call[name] = (...args) => {
    if (args.length !== sig.length || !args.every((v,i) => sig[i] === 'b'
      ? typeof v === 'boolean' : Number.isInteger(v) && v >= 0 && v <= 0xffffffff))
      throw new TypeError('I1D_INPUT');
    const got = raw(...(target === 'wasm' ? args.map(Number) : args));
    if (ret === 'b') {
      if (target === 'js' && typeof got === 'boolean') return got;
      if (target === 'wasm' && (got === 0 || got === 1)) return got === 1;
      throw new TypeError('I1D_RESULT');
    }
    if (!Number.isInteger(got)) throw new TypeError('I1D_RESULT');
    if (target === 'wasm') return got >>> 0;
    if (got < 0 || got > 0xffffffff) throw new TypeError('I1D_RESULT');
    return got;
  };
}
let count = 0;
for (const {name,args,expected} of rules) {
  for (let i=0;i<args.length;i++) {
    if (call[name](...args[i]) !== expected[i]) throw new Error('rule mismatch '+name+' '+i);
    count++;
  }
}
for (const s of scenarios) {
  const p = call.permission(...s.permission);
  const e = call.eligibility(...s.eligibility);
  const stock = p && e ? call.reserve(...s.reserve) : s.reserve[0];
  if (p !== s.permitted || e !== s.eligible || stock !== s.stock)
    throw new Error('scenario mismatch '+JSON.stringify(s));
  count += 3;
}
for (const args of [[-1,1,1],[2**32,1,1],[1.5,1,1],[true,1,1],[1,1]]) {
  let refused = false;
  try { call.reserve(...args); } catch (e) { refused = e.message === 'I1D_INPUT'; }
  if (!refused) throw new Error('invalid input accepted');
}
let refused = false;
try { call.permission(1,false,false,1,1); } catch(e) { refused=e.message==='I1D_INPUT'; }
if (!refused) throw new Error('coerced boolean');
console.log('I1D_RUNTIME_PASS',target,process.execArgv.join(' ')||'default',count,'6 invalid inputs refused');
