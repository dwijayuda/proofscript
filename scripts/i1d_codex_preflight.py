"""Run and audit fixed, non-held-out I1d fixtures using ChatGPT-authenticated Codex.

This entry point has no held-out mode and cannot write study records.
"""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
from uuid import UUID

from i1d_agent_eval import MAX_OUTPUT_TOKENS, MAX_SECONDS, ROOT, canonical, digest
from i1d_run_study import MAX_FILE, MAX_RESPONSE, StudyError, require, save


FIXTURE_TASK = "S00"
FIXTURES = ("conventional", "lean", "proofscript") * 2
MODEL = "gpt-6.2-sol"
SETTINGS = ("forced_login_method=\"chatgpt\"", "model_provider=\"openai\"",
            "model_reasoning_effort=\"low\"", "service_tier=\"default\"",
            "approval_policy=\"never\"", "web_search=\"disabled\"",
            "features.shell_tool=false", "features.multi_agent=false", "features.multi_agent_v2=false",
            "features.memories=false", "features.hooks=false", "features.plugins=false")
ARGS = ("exec", "--ignore-user-config", "--ignore-rules", "--ephemeral", "--json",
        "--skip-git-repo-check", "--sandbox", "read-only", "--color", "never",
        "--model", MODEL, *(arg for setting in SETTINGS for arg in ("-c", setting)),
        "--output-schema", "schema.json", "--output-last-message", "last.json", "-")
QUOTA = re.compile(r"usage limit|rate.limit|quota exceeded|too many requests|\b429\b", re.I)
SAFE_ENV = ("PATH", "PATHEXT", "HOME", "USERPROFILE", "HOMEDRIVE", "HOMEPATH", "LOCALAPPDATA",
            "APPDATA", "SYSTEMROOT", "WINDIR", "TMP", "TEMP", "TMPDIR", "LANG", "LC_ALL",
            "CODEX_HOME")


def fixture(arm):
    names = ["solution.c"] if arm == "conventional" else ["Trial.lean", "TrialProof.lean"]
    prompt = ("Non-study fixture: given enabled: Boolean and left, right: unsigned 32-bit words, "
              "return true exactly when enabled is true and left equals right. "
              "Return JSON mapping the requested filenames to complete source. Use no tools. ")
    if arm == "conventional":
        prompt += ("Provide C11 solution.c with #include <stdint.h> and function "
                   "_Bool solution(_Bool enabled, uint32_t left, uint32_t right).")
    else:
        prompt += ("Provide Trial.lean with Trial.solution (enabled : Bool) (left right : BitVec 32) : Bool, "
                   "using if enabled then decide (left = right) else false. Provide TrialProof.lean importing "
                   "Trial and proving Trial.correct (enabled : Bool) (left right : BitVec 32) : "
                   "Trial.solution enabled left right = true ↔ (enabled = true ∧ left = right), without new axioms.")
    schema = {"type": "object", "properties": {name: {"type": "string"} for name in names},
              "required": names, "additionalProperties": False}
    return prompt.encode("utf-8"), schema


def unique_object(pairs):
    obj = {}
    for name, value in pairs:
        require(name not in obj, "duplicate JSON key")
        obj[name] = value
    return obj


def parse(raw):
    return json.loads(raw, object_pairs_hook=unique_object)


def classify(stdout, last, exit_code, arm):
    """Derive a receipt from Codex events and the separately written final message."""
    events = [parse(line) for line in stdout.splitlines() if line.strip()]
    require(all(isinstance(event, dict) for event in events), "bad CLI event")
    require(all(isinstance(event.get("type"), str) for event in events), "bad CLI event type")
    kinds = [event["type"] for event in events]
    threads = [event.get("thread_id") for event in events if event["type"] == "thread.started"]
    require(len(threads) <= 1, "multiple threads in one invocation")
    thread = threads[0] if threads else None
    if threads:
        require(isinstance(thread, str) and str(UUID(thread)) == thread, "invalid CLI thread ID")
    completed = [event.get("usage") for event in events if event["type"] == "turn.completed"]
    require(len(completed) <= 1, "multiple completed turns")
    usage = completed[0] if completed else None
    if completed:
        require(isinstance(usage, dict), "missing CLI usage")
        keys = ("input_tokens", "cached_input_tokens", "output_tokens")
        require(all(type(usage.get(key)) is int and usage[key] >= 0 for key in keys), "invalid CLI usage")
        require(usage["cached_input_tokens"] <= usage["input_tokens"], "invalid cache telemetry")
    problems = [str(event.get("message") or event.get("error") or "") for event in events
                if event["type"] in {"error", "turn.failed"}]
    receipt = {"thread_id": thread, "usage": usage, "served_model_revision": None,
               "provider_request_id": None, "files": None}
    if exit_code not in (0, None) and not completed and any(QUOTA.search(err) for err in problems):
        return {**receipt, "status": "quota_pause"}
    if exit_code is None:
        return {**receipt, "status": "timeout"}
    if problems or exit_code:
        return {**receipt, "status": "cli_error"}
    require(kinds[:2] == ["thread.started", "turn.started"] and kinds.count("turn.started") == 1
            and kinds[-1:] == ["turn.completed"], "unexpected CLI turn lifecycle")
    require(usage is not None and usage["input_tokens"] > 0 and usage["output_tokens"] > 0,
            "missing or zero CLI turn usage")
    messages = []
    for event in events[2:-1]:
        item = event.get("item")
        require(event["type"] in ("item.started", "item.updated", "item.completed")
                and isinstance(item, dict) and item.get("type") in ("reasoning", "agent_message"),
                "unexpected CLI event, tool activity or model reroute")
        if event["type"] == "item.completed" and item["type"] == "agent_message":
            require(isinstance(item.get("text"), str), "malformed CLI message")
            messages.append(item["text"])
    if usage["output_tokens"] > MAX_OUTPUT_TOKENS:
        return {**receipt, "status": "token_threshold_overrun"}
    if not messages or last is None or messages[-1].strip() != last.decode("utf-8").strip():
        return {**receipt, "status": "invalid_output"}
    try:
        files = parse(last)
        require(isinstance(files, dict) and set(files) == set(fixture(arm)[1]["required"]),
                "unexpected source inventory")
        require(all(isinstance(source, str) and 0 < len(source.encode("utf-8")) <= MAX_FILE
                    for source in files.values()), "invalid source body")
    except (StudyError, ValueError):
        return {**receipt, "status": "invalid_output"}
    return {**receipt, "status": "completed", "files": files}


def cli_identity(cli, env, cwd):
    require(cli.is_absolute() and cli.is_file(), "provide the absolute path to the native Codex binary")
    version = subprocess.check_output([cli, "--version"], cwd=cwd, env=env, timeout=15, text=True).strip()
    require(re.fullmatch(r"codex-cli \d+\.\d+\.\d+(?:[-+][\w.\-]+)?", version), "unexpected Codex version")
    with cli.open("rb") as stream:
        return {"version": version, "sha256": hashlib.file_digest(stream, "sha256").hexdigest()}


def verify_login(cli, env, cwd):
    status = subprocess.run([cli, "login", "--config", SETTINGS[0], "status"], cwd=cwd, env=env,
                            timeout=15, capture_output=True, text=True)
    lines = (status.stdout + "\n" + status.stderr).splitlines()
    require(status.returncode == 0 and any(line.strip() == "Logged in using ChatGPT" for line in lines),
            "ChatGPT CLI login required (use official codex login)")


def capture(cli, env, evidence, arm):
    prompt, schema = fixture(arm)
    before = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="i1d-codex-") as temp:
        cwd = Path(temp)
        (cwd / "schema.json").write_bytes(canonical(schema))
        with (evidence / "stdout.jsonl").open("xb") as out, (evidence / "stderr.txt").open("xb") as err:
            try:
                exit_code = subprocess.run([cli, *ARGS], input=prompt, stdout=out, stderr=err,
                                           cwd=cwd, env=env, timeout=MAX_SECONDS).returncode
            except subprocess.TimeoutExpired:
                exit_code = None
        final = cwd / "last.json"
        if final.exists():
            require(final.is_file() and not final.is_symlink() and final.stat().st_size <= MAX_RESPONSE,
                    "invalid CLI final-message file")
            (evidence / "last.json").write_bytes(final.read_bytes())
    return {"exit_code": exit_code, "seconds": time.monotonic() - before}


def receipt(evidence, arm, timing):
    files = {}
    for name in ("stdout.jsonl", "stderr.txt", "last.json"):
        path = evidence / name
        if name != "last.json" or path.exists():
            require(path.is_file() and not path.is_symlink() and path.stat().st_size <= MAX_RESPONSE,
                    "missing or oversized CLI evidence")
            files[name] = path.read_bytes()
    require(set(timing) == {"exit_code", "seconds"} and
            (timing["exit_code"] is None or type(timing["exit_code"]) is int) and
            type(timing["seconds"]) in (int, float) and math.isfinite(timing["seconds"])
            and timing["seconds"] >= 0, "invalid invocation timing")
    return {"kind": "i1d_non_held_out_codex_preflight", "arm": arm, **timing,
            "raw_sha256": {name: digest(raw) for name, raw in files.items()},
            **classify(files["stdout.jsonl"], files.get("last.json"), timing["exit_code"], arm)}


def audit(out):
    seen = set()
    rows = []
    for index, arm in enumerate(FIXTURES, 1):
        evidence = out / f"fixture-{index:02}"
        if not evidence.exists():
            break
        row = parse((evidence / "receipt.json").read_bytes())
        require(parse((evidence / "start.json").read_bytes()) == start_record(arm), "fixture start evidence changed")
        timing = parse((evidence / "invocation.json").read_bytes())
        require(row == receipt(evidence, arm, timing),
                "receipt differs from raw evidence")
        if row["thread_id"] is not None:
            require(row["thread_id"] not in seen, "reused Codex thread")
            seen.add(row["thread_id"])
        rows.append(row)
    require({p.name for p in out.glob("fixture-*")} == {f"fixture-{i:02}" for i in range(1, len(rows)+1)},
            "gapped fixture sequence")
    return rows


def start_record(arm):
    prompt, schema = fixture(arm)
    return {"arm": arm, "stdin_sha256": digest(prompt), "schema_sha256": digest(canonical(schema))}


def quota_gate(rows, resume):
    if rows and rows[-1]["status"] == "quota_pause":
        require(resume, "quota pause; resume only after the subscription allowance resets")
    else:
        require(not resume, "no recorded quota pause to resume")
        require(not rows or rows[-1]["status"] == "completed", "review the failed preflight before continuing")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--execute", action="store_true")
    mode.add_argument("--audit-only", action="store_true")
    parser.add_argument("--codex", type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--limit", type=int, default=1)
    parser.add_argument("--resume-after-quota", action="store_true")
    args = parser.parse_args()
    out = args.out.resolve()
    require(not out.is_relative_to(ROOT), "keep preflight evidence outside the Git checkout")
    binding_base = {"kind": "i1d_codex_preflight_v1", "argv": list(ARGS), "model_requested": MODEL,
                    "runner_sha256": digest(Path(__file__).read_bytes()), "fixtures": list(FIXTURES)}
    binding = out / "binding.json"
    if args.audit_only:
        old = parse(binding.read_bytes())
        require(old == {**binding_base, "cli": old.get("cli")} and isinstance(old["cli"], dict),
                "preflight binding changed")
        rows = audit(out)
        print(json.dumps({"preflight_only": True, "audit": [row["status"] for row in rows]}))
        return 0
    require(args.codex is not None and 1 <= args.limit <= len(FIXTURES), "Codex binary and valid limit required")
    env = {key: os.environ[key] for key in SAFE_ENV if key in os.environ}
    with tempfile.TemporaryDirectory(prefix="i1d-codex-identity-") as tmp:
        bound = {**binding_base, "cli": cli_identity(args.codex, env, tmp)}
        verify_login(args.codex, env, tmp)
    if not out.exists():
        out.mkdir()
        save(binding, bound)
    require(parse(binding.read_bytes()) == bound, "CLI, settings or fixture binding changed")
    rows = audit(out)
    quota_gate(rows, args.resume_after_quota)
    for index in range(len(rows), min(len(rows) + args.limit, len(FIXTURES))):
        arm = FIXTURES[index]
        evidence = out / f"fixture-{index+1:02}"
        evidence.mkdir()  # exclusive before any live launch; an interruption cannot silently replay
        save(evidence / "start.json", start_record(arm))
        timing = capture(args.codex, env, evidence, arm)
        save(evidence / "invocation.json", timing)
        row = receipt(evidence, arm, timing)
        save(evidence / "receipt.json", row)
        audit(out)
        print(json.dumps({"fixture": index+1, "arm": arm, "status": row["status"],
                          "thread_id": row["thread_id"], "usage": row["usage"]}), flush=True)
        if row["status"] != "completed":
            return 3 if row["status"] == "quota_pause" else 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (StudyError, OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print(f"I1D_CODEX_PREFLIGHT_BLOCKED {error}", file=sys.stderr)
        sys.exit(2)
