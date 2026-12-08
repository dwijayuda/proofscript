"""Non-held-out regression fixtures and optional live Docker containment probe."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
from i1d_agent_eval import canonical
from i1d_codex_preflight import audit, classify, quota_gate, receipt, start_record
from i1d_judge_isolation import attach, run_container
from i1d_run_study import MAX_RESPONSE, StudyError, save


THREAD = "fe897c2e-1f15-4506-bafd-fa7407056b98"
SOURCE = {"solution.c": "int sample;"}
USAGE = {"input_tokens": 120, "cached_input_tokens": 100, "output_tokens": 27}


def cli_events(thread=THREAD, usage=USAGE, source=SOURCE):
    return b"".join(map(canonical, [
        {"type": "thread.started", "thread_id": thread}, {"type": "turn.started"},
        {"type": "item.completed", "item": {"id": "item_0", "type": "agent_message", "text": json.dumps(source)}},
        {"type": "turn.completed", "usage": usage},
    ]))


class CliContract(unittest.TestCase):
    def test_attach_stream_bounds(self):
        py = [sys.executable, "-B", "-c"]
        self.assertEqual(attach([*py, "import sys; print(sys.stdin.read(), end='')"], b"fixture", os.environ, 10),
                         b"fixture")
        with self.assertRaisesRegex(StudyError, "container output limit"):
            attach([*py, f"import sys; sys.stdout.buffer.write(b'x' * {MAX_RESPONSE + 1})"], b"", os.environ, 10)
        with self.assertRaises(subprocess.TimeoutExpired):
            attach([*py, "import time; time.sleep(20)"], b"", os.environ, 0.1)

    def test_usage_provenance_and_inventory(self):
        result = classify(cli_events(), canonical(SOURCE), 0, "conventional")
        # The raw final message is compared to the event text. Here the
        # bytes differ, even though both JSON documents decode identically.
        self.assertEqual(result["status"], "invalid_output")
        result = classify(cli_events(), json.dumps(SOURCE).encode(), 0, "conventional")
        self.assertEqual(result["status"], "completed")
        self.assertEqual(result["thread_id"], THREAD)
        self.assertEqual(result["usage"], USAGE)
        self.assertIsNone(result["served_model_revision"])
        self.assertIsNone(result["provider_request_id"])
        self.assertEqual(classify(cli_events(), json.dumps(SOURCE).encode(), 0, "lean")["status"],
                         "invalid_output")

    def test_quota_pause_preserves_unknown_usage(self):
        raw = canonical({"type": "thread.started", "thread_id": THREAD})
        raw += canonical({"type": "turn.started"})
        raw += canonical({"type": "turn.failed", "error": {"message": "You've hit your usage limit."}})
        result = classify(raw, None, 1, "conventional")
        self.assertEqual(result["status"], "quota_pause")
        self.assertIsNone(result["usage"])
        with self.assertRaises(StudyError):
            quota_gate([result], False)
        quota_gate([result], True)
        with self.assertRaises(StudyError):
            quota_gate([], True)
        with self.assertRaises(StudyError):
            quota_gate([{"status": "cli_error"}], False)
        self.assertEqual(classify(raw, None, None, "conventional")["status"], "timeout")
        self.assertEqual(classify(cli_events(usage={**USAGE, "output_tokens": 12001}), None, 0,
                                  "conventional")["status"], "token_threshold_overrun")

    def test_reroutes_tools_and_ambiguous_metadata_fail_closed(self):
        raw = cli_events()
        for item in ("command_execution", "mcp_tool_call", "web_search"):
            with self.subTest(item=item), self.assertRaises(StudyError):
                classify(raw.replace(b"agent_message", item.encode()), None, 0, "conventional")
        for usage in ({**USAGE, "output_tokens": True}, {**USAGE, "cached_input_tokens": 121}, None):
            with self.subTest(usage=usage), self.assertRaises(StudyError):
                classify(cli_events(usage=usage), None, 0, "conventional")
        reroute = canonical({"type": "error", "message": "model rerouted: different model"})
        self.assertEqual(classify(reroute + raw, None, 0, "conventional")["status"], "cli_error")

    def test_raw_receipts_replay_but_duplicate_threads_do_not(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp)
            for index, arm in ((1, "conventional"), (2, "lean")):
                folder = out / f"fixture-{index:02}"
                folder.mkdir()
                save(folder / "start.json", start_record(arm))
                timing = {"exit_code": 0, "seconds": 1}
                save(folder / "invocation.json", timing)
                (folder / "stdout.jsonl").write_bytes(cli_events())
                (folder / "stderr.txt").touch()
                (folder / "last.json").write_bytes(json.dumps(SOURCE).encode())
                save(folder / "receipt.json", receipt(folder, arm, timing))
                if index == 1:
                    self.assertEqual(len(audit(out)), 1)
            with self.assertRaisesRegex(StudyError, "reused Codex thread"):
                audit(out)
            (out / "fixture-01" / "stderr.txt").write_text("changed")
            with self.assertRaisesRegex(StudyError, "differs from raw evidence"):
                audit(out)


def docker_probe(docker):
    # Statically link the trusted probe using the runner's existing gcc. No
    # registry image, model output, held-out data, host bind or remote request.
    source = Path(__file__).with_name("judge_isolation_probe.c")
    with tempfile.TemporaryDirectory(prefix="i1d-container-probe-") as cwd:
        subprocess.run(["gcc", "-std=c11", "-Werror", "-static", str(source), "-o", "probe"], cwd=cwd, check=True)
        subprocess.run(["tar", "-cf", "rootfs.tar", "probe"], cwd=cwd, check=True)
        with (Path(cwd) / "rootfs.tar").open("rb") as tar:
            image = subprocess.check_output([docker, "import", "-"], stdin=tar, timeout=60).decode().strip()
        try:
            answer, cid = run_container(docker, image, "/probe", ["check"], b"trusted preflight\n", 20)
            if answer != b"I1D_JUDGE_ISOLATION_PROBE_PASS\n":
                raise RuntimeError("unexpected runtime containment probe result")
            exists = subprocess.run([docker, "container", "inspect", cid], stdout=subprocess.DEVNULL,
                                    stderr=subprocess.DEVNULL, timeout=20)
            if not exists.returncode:
                raise RuntimeError("probe container was not removed")
            print(answer.decode().strip())
        finally:
            subprocess.run([docker, "image", "rm", image], check=True, timeout=30)


if __name__ == "__main__":
    arg = argparse.ArgumentParser()
    arg.add_argument("--docker-probe", type=Path)
    args = arg.parse_args()
    if args.docker_probe:
        docker_probe(args.docker_probe)
    else:
        unittest.main(argv=[sys.argv[0]])
