# I1d held-out evaluation packets

For the subscription-funded candidate, see [I1d subscription runner](../../docs/I1D-SCALAR-PILOT.md#subscription-funded-runner-candidate). The new entry points accept only S00 preflight. Sections below preserve the frozen study and its original exact-model/hard-budget coordinator contract.

**Active owner-authorized protocol: 9 held-out tasks × 2 repetitions × 3 arms = 54 actual runs.** The 30-task bank is unchanged. See the amendment in docs/I1D-SCALAR-PILOT.md. Older instructions below referring to 270 runs or no reduced approval are historical and superseded by this active protocol. The current scripts default only to the frozen 54-run plan.

Frozen 30 tasks (P01–P10, I01–I10, E01–E10) and independently expressed Nat/Prop specifications and Python natural-number oracle. These are distinct from the three pilot rules. Use `python3 scripts/i1d_agent_eval.py prepare /tmp/i1d-study` to generate 270 matched packets and judge-only vectors. The public packet has only the task/contract and exact theorem statement, not its proof, judge vectors, implementation or answer. Isolate fresh model sessions from judge-only files and the repository task oracle. Public task names are not secret. This is a held-out-from-pilot task split, not a guarantee of secrecy from future models or proof of contamination absence.

## Execution contract

Actual model execution is NOT provided by this repository or CI. Use an authorized independent agent runner and isolated judge, same model/version/settings for all arms. Fixed per-run limits and balanced arm order in plan.json. Give only a prompt and approved minimal read-only tool docs. Do not allow network or filesystem access to the judge materials or previous solutions. Collect exact invocation IDs, model metadata, full transcripts, actual token telemetry, attempt logs and independent judge logs. Failures are records, not exclusions. Do not use templates, deterministic generators or current-chat responses as independent model repetitions. No reduced protocol approved.

For formal arms, compile the returned source and proof modules (Trial.lean and TrialProof.lean) in a disposable isolation boundary, generate a separate Judge module importing Trial and the independently specified theorem statement, require an exact example of that type via Trial.correct, audit both solution and correct theorem's axiom closure with pinned Lean collectAxioms (only propext, Classical.choice, Quot.sound), reject unsafe/extern/implemented_by solution overrides, fresh leanchecker replay; compare actual executable results to judge-only vectors. For ProofScript, stage only the submitted trusted-reviewed scalar declaration in a disposable exact Git revision, run existing I1c check/emit/verify from separate clean environments; check actual C11/JS/Wasm against the same vectors using canonical ABI. Conventional C arm compile returned C11 file with gcc/clang; run solution against same vectors. No tests-as-proof claims. Judge arbitrary agent code only inside an externally enforced no-secret, no-network, bounded sandbox; CI never runs arbitrary submitted code. The included judge candidate and external runner must be inspected before measurements qualify. Do not rely on agent self-reported correctness.

Per run record JSON filename unique; keys: id, task_sha256, protocol_sha256, kind="actual_agent_run", model, model_revision, settings (same across arms), session_id, transcript_sha256, judge_evidence_sha256, status (completed/invalid/refused/timeout/error/blocked), attempts, seconds, input_tokens, output_tokens, functional_pass, proof_pass, portability_pass, source_bytes, proof_bytes, artifact_bytes. Null means unavailable/not applicable, not zero. Hashes refer to retained immutable artifacts, not proof of truthful telemetry. Report repair attempts as max(attempts-1,0). Do not declare partial ledgers complete. `python3 scripts/i1d_agent_eval.py report /path/to/records` aggregates per-arm denominators, failure counts, token/time/size metrics and exits nonzero when any run missing. Human review of transcripts, logs, budgets and judge evidence remains essential.

Study status: zero of 54 trials measured. Eligibility for held-out measurement still requires the protocol and isolation approvals described in the subscription runner section. The practical pilot has its own CI evidence.

## Isolated judge candidate

After building pinned Lean and ProofScript in a disposable no-secret sandbox with network disabled, and reviewing the submission, run:

```sh
python3 scripts/i1d_judge.py --task P01 --arm proofscript --submission /sandbox/submission --output /sandbox/judge-result.json --isolated-and-reviewed
```

Use `lean` and `conventional` arms with identical task IDs. The judge compiles separate source and proof modules, constructs the independent required proposition, audits axioms and fresh kernel replay, runs the named source against the oracle, and for ProofScript creates an isolated local Git revision to exercise existing check/emit/verify and actual three-target outputs. Conventional C is executed in a separate child process. The flag is only an attestation, **not a sandbox**. Lexical prechecks are defense in depth, not a language/security proof. External containment and reviewer inspection remain necessary; judge code and outputs have not yet been validated on arbitrary submissions. This is not an automated model runner. No actual agent results claimed.


## Optional actual-study coordinator (no provider installed)

scripts/i1d_run_study.py is a standard-library-only orchestrator for separately reviewed, externally isolated adapters. It does not include a provider implementation, download tools, spend credits by default, or perform sandbox setup. The available agent arm is a model receiving a fresh task context and optional previous attempts within one run, with judge-provided pass/fail feedback only. The judge executes all required deliverables; the model is not asked to pretend it ran tools. Freeze the actual model/version/settings and adapter/containment review before measurement. All arms share the same configuration and budgets.

Config JSON fields: model, model_revision, settings (object), adapter_review (reference to review), judge_isolation_review (reference to containment review), authorized_actual_calls (true only after operator authorization), model_command and judge_command (argv arrays, absolute executable path first), model_env (list of environment variable NAMES, not values). Put config and credentials outside the repository. Model adapter receives request JSON on stdin and returns JSON on stdout: kind=provider_response, session_id, model, model_revision, settings, provider_request_id (unique real provider invocation), provider_evidence (retained actual provider metadata), input_tokens and output_tokens (actual usage integers), status (completed/refused/invalid/error), files (exact name-to-text map when completed). No model-supplied token estimates or fake request IDs. Adapter must have no access to judge material, repository oracle, previous sessions or other outputs. Run it in an externally controlled environment; cwd alone is not containment.

Judge adapter receives only task ID, arm, fixed submitted filenames and text, submission_sha256. Run the pinned judge from a **separate no-network, no-secret, resource-bounded sandbox**, with trusted source review and protection of judge files/results. Return kind=isolated_judge_result, task, arm, submission_sha256, isolation_evidence, judge_evidence, functional_pass, proof_pass, portability_pass, source_bytes, proof_bytes, artifact_bytes. Nonapplicable fields are null. The adapter is responsible for externally enforced isolation and immutable raw proof/runtime logs, not self-attestation by submitted code. Never run untrusted submissions on a credential-bearing machine. The coordinator retains full raw provider and judge envelopes and hashes, but cannot prove provider honesty or containment.

Example operator commands (no actual calls unless explicitly enabled):

    python3 scripts/i1d_run_study.py --self-test
    python3 scripts/i1d_run_study.py --config /private/study-config.json --out /private/study-results --execute --limit 1
    python3 scripts/i1d_run_study.py --config /private/study-config.json --out /private/study-results --audit-only

Limit is a pause/resume control, not a reduced acceptance gate. It never changes the 270 required records. The coordinator binds the exact config/task/protocol/coordinator hashes, enforces cumulative tokens/attempts and wall time, rejects reused provider invocation IDs, creates exclusive evidence records, and stops on adapter failure or interrupted run rather than silently replacing data. Inspect interrupted evidence and document failures before any retry. Audit checks recorded raw evidence hashes, identities and telemetry totals; it is not a proof of independent execution. No actual agent measurements exist yet. CI runs only the schema self-test and the existing author-controlled judge smoke, neither of which contributes a trial.


## Optional OpenAI adapter candidate

`scripts/i1d_openai_adapter.py --execute` implements the model-side contract with Python standard-library HTTPS against the documented Responses API (https://developers.openai.com/api/reference/resources/responses/methods/create, structured output https://developers.openai.com/api/docs/guides/structured-outputs). It uses strict JSON source-file schema, no tools/retrieval, store=false, fixed HTTPS endpoint, no redirects, no ambient proxy, no automatic retries, and actual response usage and x-request-id. No model chosen: use a provider-supported dated snapshot and configure that exact name as both model and model_revision. Model/version mismatch or absent usage is a refusal, not a synthetic result. Some settings are model-specific; verify compatibility before freezing the study. Do not relax the matched budgets if a model refuses a request. Set OPENAI_API_KEY privately in the operator environment; never commit credentials or paste them into chat. This optional adapter is not an adopted dependency or authorization for API spending. It needs explicit operator approval, model-side containment review and a separate isolated judge adapter. The coordinator does not provide that isolation.

The model_command config is an argv list such as ["/absolute/path/to/python3","/absolute/path/to/repo/scripts/i1d_openai_adapter.py","--execute"], and model_env includes "OPENAI_API_KEY". The judge command must still be separately configured and reviewed. Offline CI runs only --self-test, with synthetic protocol fixtures clearly separate from actual trial records. No live request made or billed. The adapter's raw response evidence is not a signed proof of provider authenticity; retain and review actual provider telemetry. API usage may be billable; the owner must select model and authorize budget independently of the staged code approval.


## Direct judge-side JSON adapter

Inside an operator-provisioned, reviewed no-network/no-secret resource-bounded environment at the expected tracked revision, with Lean baseline already built, the judge command can terminate in:

    python3 scripts/i1d_judge.py --adapter --expected-revision <exact-reviewed-SHA> --isolation-review /private/review-receipt.txt --isolated-and-reviewed

An external launcher must place each submission in that isolated environment and provide the review receipt. The coordinator's judge_command should invoke that launcher, NOT the bare judge on an ordinary host. This implementation does not create a sandbox. The adapter validates the exact JSON envelope and submission hash before writing fixed file names, refuses dirty/mismatched revision, credentials, missing baseline and incorrect Lean version, records tool versions, independent raw judge logs, proof/runtime outcome, exact emitted bundle file hashes and manifest where applicable, and returns the coordinator's expected JSON. Full generated bundles are still ephemeral in the judge; the source/proof and manifest/hash evidence are retained by the coordinator. Retain actual bundle archives separately if needed. Judge evidence and review references are not cryptographic attestations. Invalid source/proof lexical prechecks are negative judgments rather than transport failures. The actual isolation and review of each submitted program remain operator responsibilities.

CI executes only `--adapter-self-test` (two trusted non-held-out C fixtures and malformed envelope refusals) and the separate trusted three-arm smoke; neither is actual agent measurement. No model key or new dependency is required for these tests.

## Active reduced plan verification

`python3 scripts/i1d_agent_eval.py self-test` checks the exact nine tasks, 54 unique runs, 18 per arm, family/arm-position balance, unchanged budgets, and nonvacuous oracles. `prepare` creates the 54 packets and nine judge-only files, with study ID and selected tasks in the manifest. `report` refuses incomplete ledgers and reports arm totals, per-task summaries and matched differences by family, with explicit missingness and task means. Do not reuse an earlier full-plan ledger or switch subset after measurement. Actual model and external isolation remain required. No model calls have been made.


## Execution blocker research (active reduced study)

See 2026-12-08 research in docs/I1D-SCALAR-PILOT.md for cost assumptions, pinned model candidate, credential separation, optional VM/rootless-container isolation and required controls. Adapter attestation flag alone is not isolation. Judge shares trusted producer baseline only: separate fresh check and emit kernel replays and receipt equality, independent verify freshly rebuilt. Timing markers are infrastructure feasibility evidence, not agent results. Existing 900s budget unchanged. Actual access and reviewed isolation outstanding; 0/54. No spending or new runtime adopted.


## Deferred experiment — active status

Owner deferred I1d.2 on 2026-12-08 with 0/54 actual trials; requirements and code preserved unchanged. The candidate subscription amendment has not been approved and S00 preflight is not measurement. Keep held-out task bank and study protocol frozen at 3b8b537ef7de99485eb0077d29e466c507540536; if the latest technical CI fails, document any necessary reviewed repair and verify exact head without changing task contracts. A future resume must use frozen revision and explicitly approved model/isolation protocol, not I2-expanded profile. Do not run study or record fabricated results under current planning authorization. See docs/STAGED-DEVELOPMENT.md and docs/I2-RESEARCH-ROADMAP.md.
