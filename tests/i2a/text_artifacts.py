"""Independent native fixture oracle; no new dependencies."""
import ctypes as ct
import pathlib
import subprocess
import tempfile

root = pathlib.Path("i2a-evidence").resolve()
edges = [0,1,2,3,2147483647,2147483648,4294967294,4294967295]
u32 = ct.c_uint32
mask = (1 << 32) - 1
for cc in ("gcc", "clang"):
    for opt in ("-O0", "-O2"):
        with tempfile.TemporaryDirectory() as tmp:
            keep = []
            def load(name, argtypes):
                so = pathlib.Path(tmp) / (name + ".so")
                subprocess.run([cc, "-std=c11", opt, "-shared", "-fPIC",
                                "-pedantic-errors", str(root / (name + ".c")),
                                "-o", str(so)], check=True, timeout=60)
                lib = ct.CDLL(str(so))
                keep.append(lib)
                f = lib.ps_run
                f.argtypes = argtypes
                f.restype = u32
                return f
            calc = load("calc", [ct.c_bool,u32,u32])
            unit = load("unit", [u32])
            towers = [(n,load("double"+str(n),[u32]),
                       load("branch"+str(n),[ct.c_bool,u32])) for n in (10,20,50,100)]
            count = 0
            for x in edges:
                assert unit(x) == 0
                count += 1
                for n,d,b in towers:
                    assert d(x) == (x << n) & mask
                    count += 1
                    for v in (False,True):
                        assert b(v,x) == (x + n*(1 if v else 2)) & mask
                        count += 1
                for y in edges:
                    for v in (False,True):
                        assert calc(v,x,y) == ((x-y if v else x+y)+7) & mask
                        count += 1
            print("I2A_C_NATIVE_FIXTURES_PASS",cc,opt,count,"observations")
