"""Execute actual manually certified experiment artifacts, not I1b admission."""
import pathlib, subprocess, sys, tempfile
from compare import EDGE,expected
out=pathlib.Path(sys.argv[1]).resolve()
names=["add","sub","below","debit","share"]
pairs=[(x,y) for x in EDGE for y in EDGE]
want=[expected(x,y) for x,y in pairs]
def check(label,r):
    v=[tuple(map(int,x.split())) for x in r.strip().splitlines()]
    assert v==want,(label,v[:3],want[:3])
    print(f"I1A_PS_RUNTIME_PASS {label} 49 pairs 245 results")
with tempfile.TemporaryDirectory() as d:
    d=pathlib.Path(d)
    harness=d/"h.c"
    harness.write_text('#include <stdint.h>\n#include <stdio.h>\n#include <inttypes.h>\n'+
        '\n'.join(('extern _Bool' if n=="below" else 'extern uint32_t')+f' ps_{n}(uint32_t,uint32_t);' for n in names)+
        '\nint main(void){uint32_t x,y;while(scanf("%" SCNu32 " %" SCNu32,&x,&y)==2)printf("%" PRIu32 " %" PRIu32 " %u %" PRIu32 " %" PRIu32 "\\n",ps_add(x,y),ps_sub(x,y),(unsigned)ps_below(x,y),ps_debit(x,y),ps_share(x,y));}\n')
    objs=[]
    for n in names:
        obj=d/(n+".o")
        subprocess.run(["gcc","-std=c11","-O2","-Dps_run=ps_"+n,"-c",str(out/(n+".c")),"-o",str(obj)],check=True)
        objs.append(str(obj))
    exe=d/"probe"
    subprocess.run(["gcc",str(harness),*objs,"-o",str(exe)],check=True)
    check("C",subprocess.check_output([str(exe)],input="".join(f"{x} {y}\n" for x,y in pairs),text=True))
    js=d/"probe.mjs"
    js.write_text('import fs from "node:fs"; import {pathToFileURL} from "node:url";\n'+
        f'const dir={str(out)!r}; const names={names!r}; const pairs={list(map(list,pairs))!r};\n'+
        'for(const ext of ["mjs","wasm"]){const fn=[];for(const n of names){const p=dir+"/"+n+"."+ext;fn.push(ext==="mjs"?(await import(pathToFileURL(p))).ps_run:new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync(p))).exports.ps_run);}\n'+
        'for(const [x,y] of pairs)console.log(fn.map(f=>Number(f(x,y))>>>0).join(" "));}\n')
    r=subprocess.check_output(["node",str(js)],text=True).splitlines()
    check("JS","\n".join(r[:49]));check("Wasm","\n".join(r[49:]))
