// Hand-authored runtime counterparts. Opcode fixtures are not an emitter.
import assert from 'node:assert/strict';
import fs from 'node:fs';
const inc=x=>(x+1)>>>0;
const below=(x,y)=>x<y;
const update=(x,y)=>{if(x<y){const z=inc(x);return (z+z)>>>0;}return (x-1)>>>0;};
const allowed=(b,x,y)=>b?below(x,y):false;
const nested=(x,y)=>((!(x===y)?(x-y)>>>0:7)+((2+x)>>>0))>>>0;
const unit=(x,y)=>{if(x<y){const unused=inc(x);void unused;}return null;};
const unitInput=u=>{assert.equal(u,null);return u;};

const U=n=>{const a=[];do{let b=n&127;n>>>=7;a.push(b|(n?128:0));}while(n);return a;};
const vec=xs=>[...U(xs.length),...xs.flat()];
const section=(id,xs)=>[id,...U(xs.length),...xs];
const name=s=>[...U(s.length),...Buffer.from(s)];
const get=i=>[0x20,i];
const con=i=>[0x41,i];
const if1=(a,b)=>[0x04,0x7f,...a,0x05,...b,0x0b];
const specs=[
 ['inc',1,1,[...get(0),...con(1),0x6a]],
 ['update',2,1,[...get(0),...get(1),0x49,...if1(
   [...get(0),...con(1),0x6a,...get(0),...con(1),0x6a,0x6a],
   [...get(0),...con(1),0x6b])]],
 ['below',2,1,[...get(0),...get(1),0x49]],
 ['allowed',3,1,[...get(0),...if1([...get(1),...get(2),0x49],con(0))]],
 ['nested',2,1,[...get(0),...get(1),0x46,0x45,...if1([...get(0),...get(1),0x6b],con(7)),
   ...con(2),...get(0),0x6a,0x6a]],
 ['unit',2,0,[...get(0),...get(1),0x49,...if1(con(0),con(0)),0x1a]],
 ['unitInput',3,0,[...get(0),0x1a]],
];
function wasmExports(){
 const types=specs.map(([,a,r])=>[0x60,...vec(Array(a).fill([0x7f])),...vec(Array(r).fill([0x7f]))]);
 const funs=specs.map((_,i)=>U(i));
 const ex=specs.map(([n],i)=>[...name(n),0,...U(i)]);
 const bodies=specs.map(([, , ,ops])=>{const b=[0,...ops,0x0b];return [...U(b.length),...b];});
 const bytes=Uint8Array.from([0,97,115,109,1,0,0,0,...section(1,vec(types)),...section(3,vec(funs)),...section(7,vec(ex)),...section(10,vec(bodies))]);
 assert(WebAssembly.validate(bytes));
 return new WebAssembly.Instance(new WebAssembly.Module(bytes)).exports;
}
const mode=process.argv[2];
assert(['js','wasm'].includes(mode));
const e=mode==='wasm'?wasmExports():null;
function row(x,y){
 assert(Number.isInteger(x)&&x>=0&&x<=0xffffffff);
 assert(Number.isInteger(y)&&y>=0&&y<=0xffffffff);
 if(mode==='js'){
   assert.equal(unit(x,y),null);
   assert.equal(unitInput(null),null);
   return [inc(x),update(x,y),Number(below(x,y)),Number(allowed(true,x,y)),Number(allowed(false,x,y)),nested(x,y),0,0];
 }
 assert.equal(e.unit(x,y),undefined);
 assert.equal(e.unitInput(0,x,y),undefined);
 return [e.inc(x)>>>0,e.update(x,y)>>>0,e.below(x,y),e.allowed(1,x,y),e.allowed(0,x,y),e.nested(x,y)>>>0,0,0];
}
for(const line of fs.readFileSync(0,'utf8').trim().split('\n')){
 const [x,y]=line.split(' ').map(Number);
 console.log(row(x,y).join(' '));
}
