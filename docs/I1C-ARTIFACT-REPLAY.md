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
| All 16 I1b positive declarations on three targets | 12/16 positives emitted on initial candidate; initial nested false refusal; full strengthened corpus pending |
| Kernel source proofs, grammar and observed byte binding | Lean module compilation and initial 12 producer fresh replays passed; new independent full batch pending |
| Deterministic pre-expansion cost, growth tower refusal | Strengthened resource fixtures passed; initial false refusal fixed by revised estimator in candidate, full positive regression pending |
| Full physical dependency, source, proof, ABI and assumptions binding | Candidate; adversarial review required |
| CLI check/emit/verify, independent fresh rebuild | Candidate; runtime exercise required |
| 633 boundary/random pairs and nine runtime modes | Independent oracle test written; no results claimed |
| Prior 19 mutation gates and previous proof/target regressions | PASS on strengthened b28aa93f candidate; final exact-head repeat required |
| New source/proof/closure/cache/path/resource mutations | Initial test candidate; complete and verify exact failure reasons |
| Exact head push and PR CI | Pending |
| Owner approval | Not requested; I1c not complete |

CI workflow .github/workflows/i1c.yml runs prior proofs and mutation/runtime regressions and the new corpus concurrently, with exact PR head checkout. Initial workflow commit feda1c9039465f16314f855263c46f31f6f708ec; push 48027776242 passed preservation, clean Lean module build and I1b independent admission audits; remaining steps were in progress when observed. Subsequent b28aa93fb9160f3edce1048a56c020e73c8e89d7 push 48028980550 was in progress. No final gates inferred from intermediate steps. Do not interpret a queued run as success. Inspect logs, fix errors, harden and record final exact-head CI before READY_FOR_APPROVAL. No I1d work.

## Continuation evidence and optimization

Continuation evidence: initial implementation run [48027776242](https://github.com/dwijayuda/proofscript/actions/runs/48027776242) completed FAILURE after successfully emitting 12 admitted declarations (zero, high, truth, falsehood, done, identity, subtract, add, negate, equal, below, select). Original multiplicative resource estimate falsely refused nested with PS_ARTIFACT_BUDGET. It also incurred approximately 119 seconds for each per-declaration fresh kernel replay; no initial I1c runtime or independent replay success claimed. Later path-sensitive candidate b28aa93fb9160f3edce1048a56c020e73c8e89d7 [48028980550](https://github.com/dwijayuda/proofscript/actions/runs/48028980550) passed deterministic resource fixtures, complete I1b independent regression, all previous defining-module audits and native/model probes, T7 18 artifact replays/19 mutations/39,879 runtime results and T8 independent decoder and path tests. Its full new I1c corpus remained running at observation.

New batched candidate cdcaf3b7a0c0c7539b0784f262437fd6303f224f names proofs by exact source, elaborates the trusted fixture once per batch, independently reconstructs and freshly kernel-checks all source/budget/byte/semantic/grammar declarations together in each of separate producer and verifier processes. No cached producer certificate trusted. Single-declaration CLI uses the same machinery; positive batch max 32, distinct trusted names and per-command heartbeat limit. Expected reduction from 32 full corpus fresh kernel replays to 2, not yet a measured benchmark. New exact diagnostic negatives include rehashed operator mutations on all three targets, unauthorized source axiom, canonical JSON field mutations, and data-only evidence archive (48 files plus receipts, manifests and oracle). No change to prior proof modules or tests. CI concurrency supersedes earlier same-event runs; separate push and PR evidence still required. New candidate runs 48033541368 / 48033552324 queued at observation. Final exact head must be recovered and tested again.
