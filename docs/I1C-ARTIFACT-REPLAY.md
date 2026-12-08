# I1c — Bounded artifacts and independent replay

**State: IN_PROGRESS.** Owner approved I1b at `67b6a706db89c943f5dc05c614df29a0b55fe84c` and authorized only I1c. I1b exact-head push 48011782571 and PR 48011790944 succeeded. Separate branch feature/i1c-artifact-replay, based directly on I1b. No merge, new profile, dependency adoption or I1d.

## Candidate architecture and claim boundary

Reuse I1b named elaborated declaration admission, typed Core, T6 canonical lowering, and T7 exact byte and grammar theory. Add ProofScript/ArtifactPipeline.lean without modifying approved modules. All 11 constructors are covered by the preflight cost recurrence. It tracks substituted let cost via a de Bruijn indexed environment of positive path/work summaries. Sequential composition multiplies syntactic path counts and sums each side's work scaled by the other side's path count, plus per-path overhead. This bounds straight-line chains additively and conservatively accounts for C/JS continuation duplication; both alternative branches are included. Arithmetic saturates at 1025. Refuse either count/work >1024, >16 arguments, and post-emission file >65536 bytes. Admission itself retains its 512 quotation visits, 128 depth and logical closure fuel. This is a conservative engineering guard, not yet a machine-checked size or memory theorem: audit its recurrence against actual C/JS CPS and Wasm substitution before closeout. Target generation and fits/checkBytes must never run before the preflight check. Also use bounded subprocesses and finite Lean heartbeats. No general resource/security theorem.

Emission evaluates only the admitted Core's existing canonical Artifact.artifact function. Unsafe producer evaluation is not accepted as proof; producer must also establish exact byte, source semantic and grammar theorems, then pass fresh kernel replay before any bundle is published. Independent replay re-admits the trusted original declaration, publishes both exact source proofs, checks the guard, constructs a kernel theorem from the observed byte literals using checkBytes, applies the generic exact source semantic bridge and corresponding grammar theorem, audits axioms, and rechecks exported modules with the pinned reference kernel. No producer proof source, scripts or .olean imports. A receipt records exact generated statement/proof representations, ordered signature, actual source and certificate axiom inventories and logical dependency inventory, and is compared with the independently regenerated receipt. It is not a signature or separately trusted certificate format. C11 and ECMAScript parser/elaboration and native execution remain conditional; tests are empirical. Wasm grammar is the approved restricted grammar. All semantics claims stay inside PS-Scalar-0.1.

Host CLI uses Python standard library and existing Git/Lake/Lean. The caller must select the trusted checked-out revision, source path, scope and declaration independently of the bundle. Full tracked revision/tree identity plus source bytes, pinned toolchain, exact receipt, machine-readable ordered ABI types/assumptions, target test modes, and exact artifact bytes are bound. Before build, every extracted tracked blob and the complete archive file inventory are checked against the Git tree. Ambient Lean module paths and explicit elan override variables are removed. The verifier rebuilds a distinct Git archive workspace and source module; no producer cache reused. A trusted reviewed source checkout is necessary: Lean source commands and imported metaprograms execute during elaboration. This is NOT a sandbox for arbitrary untrusted Lean projects; no automatic external dependency support. Git object database, archive, host adapters, toolchain and quiescent filesystem are TCB. No producer-selected path or script executed by verify. Complete review of physical dependency closure and environment isolation remains required.

## Candidate CLI

From the committed trusted checkout at the intended revision, with the pinned Lean toolchain available:

```sh
REV=$(git rev-parse HEAD)
python3 scripts/proofscript_i1c.py check --revision "$REV" --source tests/i1b/Sources.lean --scope I1bSources --declaration I1bSources.add
python3 scripts/proofscript_i1c.py emit --revision "$REV" --source tests/i1b/Sources.lean --scope I1bSources --declaration I1bSources.add --bundle /tmp/ps-add
python3 scripts/proofscript_i1c.py verify --revision "$REV" --source tests/i1b/Sources.lean --scope I1bSources --declaration I1bSources.add --bundle /tmp/ps-add
```

The output directory must not already exist. The verifier receives the expected source selection independently; it does not trust manifest selections. No stale producer build or additional bundle file is accepted. A nonzero status means refusal; do not use output from a failed invocation. Canonical C/JS/Wasm artifacts expose ps_run. The ABI uses ordered source arguments; C identifiers run in descending order, JS Bool/Number/null Unit, C uint32_t/_Bool/zero Unit, Wasm i32 with Bool 0/1 and zero Unit parameter / no Unit result.

## Acceptance matrix (candidate, not verified)

| Gate | Status |
|---|---|
| All 16 I1b positive declarations on three targets | Implementation and test candidate committed; pending actual execution |
| Kernel source proofs, grammar and observed byte binding | Additive candidate; pending Lean compilation and fresh replay |
| Deterministic pre-expansion cost, growth tower refusal | Candidate; review recurrence and exact diagnostic required |
| Full physical dependency, source, proof, ABI and assumptions binding | Candidate; adversarial review required |
| CLI check/emit/verify, independent fresh rebuild | Candidate; runtime exercise required |
| 633 boundary/random pairs and nine runtime modes | Independent oracle test written; no results claimed |
| Prior 19 mutation gates and previous proof/target regressions | Existing scripts unchanged; new CI invokes them |
| New source/proof/closure/cache/path/resource mutations | Initial test candidate; complete and verify exact failure reasons |
| Exact head push and PR CI | Pending |
| Owner approval | Not requested; I1c not complete |

CI workflow .github/workflows/i1c.yml runs prior proofs and mutation/runtime regressions and the new corpus concurrently, with exact PR head checkout. Initial workflow commit feda1c9039465f16314f855263c46f31f6f708ec; push 48027776242 passed preservation, clean Lean module build and I1b independent admission audits; remaining steps were in progress when observed. Subsequent b28aa93fb9160f3edce1048a56c020e73c8e89d7 push 48028980550 was in progress. No final gates inferred from intermediate steps. Do not interpret a queued run as success. Inspect logs, fix errors, harden and record final exact-head CI before READY_FOR_APPROVAL. No I1d work.
