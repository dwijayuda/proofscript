import fs from 'node:fs/promises';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
const [bundles, cases, target] = process.argv.slice(2);
const rows = JSON.parse(await fs.readFile(cases, 'utf8'));
let count = 0;
for (const {name,sig,ret,args,expected} of rows) {
  const folder = path.join(bundles, name);
  const fn = target === 'js'
    ? (await import(pathToFileURL(path.join(folder, 'artifact.mjs')))).ps_run
    : (await WebAssembly.instantiate(await fs.readFile(path.join(folder,'artifact.wasm')))).instance.exports.ps_run;
  for (let i=0;i<args.length;i++) {
    const raw = fn(...(target === 'js' ? args[i] : args[i].map((v,j) => sig[j]==='u' ? 0 : Number(v))));
    const got = target === 'js' ? raw : ret==='u' ? (raw===undefined ? null : raw) :
      ret==='b' ? (raw===0 ? false : raw===1 ? true : raw) : raw>>>0;
    if (got !== expected[i]) throw new Error(JSON.stringify({target,name,args:args[i],got,want:expected[i]}));
    count++;
  }
}
console.log('I1C_RUNTIME_PASS',target,process.execArgv.join(' ')||'default',count);
