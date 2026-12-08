// Independent handwritten opcode fixtures, not a compiler or certified encoder.
import assert from 'node:assert/strict';
const U = n => { const a=[]; do { let b=n&127; n>>>=7; a.push(b|(n?128:0)); } while(n); return a; };
const vec = xs => [...U(xs.length), ...xs.flat()];
const section = (id,xs) => [id,...U(xs.length),...xs];
const name = s => [...U(s.length),...Buffer.from(s)];
const get = i => [0x20,i];
const con = i => [0x41,i]; // these small constants fit signed LEB
const fixtures = [
 ['add',2,1,[...get(0),...get(1),0x6a]],
 ['sub',2,1,[...get(0),...get(1),0x6b]],
 ['eq',2,1,[...get(0),...get(1),0x46]],
 ['ltu',2,1,[...get(0),...get(1),0x49]],
 ['eqz',1,1,[...get(0),0x45]],
 ['branch',1,1,[...get(0),0x04,0x7f,...con(7),0x05,...con(9),0x0b]],
 ['local',2,1,[...get(1),0x21,0,...get(0)]],
 ['unit',1,0,[...get(0),0x1a]],
 ['ifLocal',2,1,[...get(1),...get(0),0x04,0x40,...con(7),0x21,0,0x05,...con(9),0x21,0,0x0b,...get(0),0x6a]],
 ['ifPrefix',2,1,[...get(1),...get(0),0x04,0x7f,...con(7),0x05,...con(9),0x0b,0x6b]],
 ['trap',0,0,[0x00]],
 ['conditionalTrap',1,0,[...get(0),0x04,0x40,0x00,0x05,0x01,0x0b]],
];
function moduleBytes(fs) {
 const types=fs.map(([,a,r])=>[0x60,...vec(Array(a).fill([0x7f])),...vec(Array(r).fill([0x7f]))]);
 const funs=fs.map((_,i)=>U(i));
 const exports=fs.map(([n],i)=>[...name(n),0,...U(i)]);
 const bodies=fs.map(([, , ,ops])=>{const b=[0,...ops,0x0b];return [...U(b.length),...b];});
 return Uint8Array.from([0,97,115,109,1,0,0,0,...section(1,vec(types)),...section(3,vec(funs)),...section(7,vec(exports)),...section(10,vec(bodies))]);
}
const bytes=moduleBytes(fixtures);
assert(WebAssembly.validate(bytes));
const {exports:e}=new WebAssembly.Instance(new WebAssembly.Module(bytes));
const guard=x=>{assert(Number.isInteger(x)&&!Object.is(x,-0)&&x>=0&&x<=0xffffffff);return x;};
const unsigned=x=>x>>>0;
const mask=0xffffffffn;
const edge=[0,1,2,3,0x7ffffffe,0x7fffffff,0x80000000,0x80000001,0xfffffffd,0xfffffffe,0xffffffff];
const pairs=edge.flatMap(x=>edge.map(y=>[x,y]));
let seed=0x128a9f4b;
const next=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed;};
for(let i=0;i<512;i++)pairs.push([next(),next()]);
for(const [x,y] of pairs){
 const a=BigInt(guard(x)),b=BigInt(guard(y));
 assert.equal(unsigned(e.add(x,y)),Number((a+b)&mask));
 assert.equal(unsigned(e.sub(x,y)),Number((a-b)&mask));
 assert.equal(e.eq(x,y),Number(a===b));
 assert.equal(e.ltu(x,y),Number(a<b));
 assert.equal(e.eqz(x),Number(a===0n));
 assert.equal(e.branch(x),a===0n?9:7);
 assert.equal(unsigned(e.local(x,y)),y);
 assert.equal(e.unit(x),undefined);
 assert.equal(unsigned(e.ifLocal(x,y)),Number((b+(a===0n?9n:7n))&mask));
 assert.equal(unsigned(e.ifPrefix(x,y)),Number((b-(a===0n?9n:7n))&mask));
}
assert.equal(e.add(0xffffffff,0),-1); // JS API signed i32 result
for(const x of [-1,2**32,-0,1.5,NaN,Infinity,'1',1n,true,null,undefined])assert.throws(()=>guard(x));
assert.throws(()=>e.trap(),WebAssembly.RuntimeError);
assert.throws(()=>e.conditionalTrap(2),WebAssembly.RuntimeError);
assert.equal(e.conditionalTrap(0),undefined);
for(const f of [
 ['underflow',0,1,[0x6a]],
 ['invalidLocal',0,1,[...get(0)]],
 ['invalidBranch',1,1,[...get(0),0x04,0x7f,...con(7),0x05,0x0b]],
 ['wrongResult',0,0,[...con(1)]],
 ['blockUnderflow',1,0,[...con(3),...get(0),0x04,0x40,0x1a,0x05,0x1a,0x0b,0x1a]],
]) {
 const bad=moduleBytes([f]);
 assert.equal(WebAssembly.validate(bad),false);
 assert.throws(()=>new WebAssembly.Module(bad),WebAssembly.CompileError);
}
console.log('WASM1_PROBE_PASS',pairs.length,'pairs; traps and validation rejection; Node',process.version,'V8',process.versions.v8);
