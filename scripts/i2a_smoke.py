"""Small exact-revision producer/verifier smoke; not full acceptance."""
import json
from pathlib import Path
import tempfile
import proofscript_i1c as old
import i2a_replay as ps

revision=old.git("rev-parse","HEAD").decode().strip()
source="tests/i2a/Named.lean"
scope="I2aNamed"
name=scope+".combine"
with tempfile.TemporaryDirectory(prefix="i2a-replay-smoke-") as temp:
    bundle=Path(temp)/"bundle"
    ps.operation("emit",revision,source,scope,name,bundle)
    ps.operation("verify",revision,source,scope,name,bundle)
    files=old.read_files(bundle)
    assert json.loads(files["manifest.json"])["format"]==ps.FORMAT
    # Rehash mutated artifact so the verifier must refuse actual bytes,
    # not just a stale hash. Use separate fresh snapshot.
    files["artifact.wasm"]+=b"\x00"
    files["manifest.json"]=ps.metadata(revision,source,scope,name,
        old.validate(revision,source,scope,name),files)
    bad=Path(temp)/"mutant"
    old.write_bundle(bad,files)
    try:
        ps.operation("verify",revision,source,scope,name,bad)
    except ValueError as e:
        if "PS_SHARED_BYTES" not in str(e):
            raise
        print("I2A_REPLAY_MUTATION_REFUSED",flush=True)
    else:
        raise AssertionError("mutated bytes accepted")
    print("I2A_NAMED_REPLAY_SMOKE_PASS",name,flush=True)
