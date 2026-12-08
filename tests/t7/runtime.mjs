// Native runtime test only; reads the exact replay-checked emitted files.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
const [dir,mode]=process.argv.slice(2);
const fns={};
for(const f of ['inc','update','below','allowed','unit','nested']){
 const p=path.resolve(dir,f,mode,'artifact.'+(mode==='js'?'mjs':'wasm'));
 if(mode==='js') fns[f]=(await import(pathToFileURL(p))).ps_run;
 else{
   const bytes=fs.readFileSync(p);
   assert(WebAssembly.validate(bytes));
   const instance=new WebAssembly.Instance(new WebAssembly.Module(bytes));
   assert.deepEqual(Object.keys(instance.exports),['ps_run']);
   fns[f]=instance.exports.ps_run;
 }
}
for(const line of fs.readFileSync(0,'utf8').trim().split('\n')){
 const [x,y]=line.split(' ').map(Number);
 const b=fns.below(x,y),t=fns.allowed(mode==='js'?true:1,x,y),f=fns.allowed(mode==='js'?false:0,x,y);
 for(const v of [b,t,f]){ if(mode==='js')assert.equal(typeof v,'boolean');else assert([0,1].includes(v)); }
 const unit=fns.unit(mode==='js'?null:0,x);
 assert.equal(unit,mode==='js'?null:undefined);
 const words=[fns.inc(x),fns.update(x,y),fns.nested(x,y)];
 if(mode==='js')for(const v of words)assert(Number.isInteger(v)&&v>=0&&v<=0xffffffff);
 console.log([words[0]>>>0,words[1]>>>0,Number(b),Number(t),Number(f),0,words[2]>>>0].join(' '));
}
