"""Launch the reviewed S00 preflight judge in a disposable, local Linux container."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from i1d_agent_eval import MAX_SECONDS, canonical, digest
from i1d_codex_preflight import FIXTURE_TASK, audit, parse
from i1d_run_study import MAX_FILE, MAX_RESPONSE, StudyError, judge_response, require


UID = "65534:65534"
MEMORY = 6 * 1024**3
TMP = "rw,nosuid,nodev,size=2g,mode=1777"
SECURITY = ["no-new-privileges"]
ENV = {"PATH": "/opt/lean/bin:/usr/local/bin:/usr/bin:/bin", "HOME": "/tmp/judge-home",
       "TMPDIR": "/tmp", "LANG": "C.UTF-8"}
DAEMON = "npipe:////./pipe/docker_engine" if os.name == "nt" else "unix:///var/run/docker.sock"
BOOTSTRAP = ("from pathlib import Path; import os,sys; Path('/tmp/judge-home').mkdir(); "
             "Path('/tmp/i1d-review.json').write_text(sys.argv[2]); "
             "os.execv(sys.executable,[sys.executable,'/i1d/scripts/i1d_judge.py','--adapter',"
             "'--expected-revision',sys.argv[1],'--isolation-review','/tmp/i1d-review.json',"
             "'--isolated-and-reviewed','--preflight-fixture'])")


def check_created(row, image, entrypoint, command):
    host, config = row["HostConfig"], row["Config"]
    expected = {"ReadonlyRootfs": True, "Privileged": False, "NetworkMode": "none",
                "Memory": MEMORY, "MemorySwap": MEMORY, "NanoCpus": 2_000_000_000,
                "PidsLimit": 128, "CapDrop": ["ALL"], "Tmpfs": {"/tmp": TMP},
                "SecurityOpt": SECURITY}
    require(row["Image"] == image and all(host.get(k) == v for k, v in expected.items()),
            "container policy mismatch")
    require(not any(host.get(k) for k in ("Binds", "Mounts", "VolumesFrom", "Devices", "DeviceRequests",
                                          "CapAdd", "PortBindings", "ExtraHosts", "PublishAllPorts")),
            "container has host access")
    require(not host.get("PidMode") and not host.get("UTSMode") and host.get("IpcMode") == "private"
            and all(m.get("Type") == "tmpfs" and m.get("Destination") == "/tmp"
                    for m in row.get("Mounts", [])), "unexpected container namespaces or mounts")
    env = config.get("Env") or []
    require(sorted(env) == sorted(f"{key}={value}" for key, value in ENV.items()), "unexpected container environment")
    require(config["User"] == UID and not config.get("Volumes") and not config.get("Tty")
            and config.get("Entrypoint") == [entrypoint] and config.get("Cmd") == command
            and config["WorkingDir"] == "/tmp" and host["LogConfig"]["Type"] == "none",
            "unexpected container execution settings")


def attach(command, payload, env, timeout):
    with tempfile.TemporaryFile() as stdin:
        stdin.write(payload)
        stdin.seek(0)
        with subprocess.Popen(command, stdin=stdin, stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE, env=env) as proc:
            def bounded_read(stream):
                raw = stream.read(MAX_RESPONSE + 1)
                if len(raw) > MAX_RESPONSE:
                    proc.kill()
                return raw

            with ThreadPoolExecutor(max_workers=2) as readers:
                stdout = readers.submit(bounded_read, proc.stdout)
                stderr = readers.submit(bounded_read, proc.stderr)
                try:
                    proc.wait(timeout=timeout)
                finally:
                    if proc.poll() is None:
                        proc.kill()
                out, err = stdout.result(), stderr.result()
            require(len(out) <= MAX_RESPONSE and len(err) <= MAX_RESPONSE, "container output limit")
            require(proc.returncode == 0 and not err, "container command failed or returned diagnostics")
            return out


def run_container(docker, image, entrypoint, command, payload, timeout, daemon=DAEMON):
    require(docker.is_absolute() and docker.is_file(), "absolute local Docker binary required")
    require(re.fullmatch(r"sha256:[0-9a-f]{64}", image) is not None, "require preloaded immutable image ID")
    require(daemon == DAEMON, "require a local Docker daemon")
    allowed = ("SYSTEMROOT", "WINDIR", "TEMP", "TMP")
    env = {key: os.environ[key] for key in allowed if key in os.environ}
    with tempfile.TemporaryDirectory(prefix="i1d-docker-client-") as client:
        prefix = [docker, "--config", client, "--host", daemon]
        raw = subprocess.check_output([*prefix, "image", "inspect", image], env=env, timeout=20)
        [im] = parse(raw)
        config = im["Config"]
        require(im["Id"] == image and im["Os"] == "linux" and not config.get("Volumes")
                and not config.get("OnBuild") and all(value.startswith("PATH=") or value in {
                    f"{key}={value}" for key, value in ENV.items()} for value in config.get("Env") or []),
                "image declares unreviewed runtime inputs")
        options = ["--pull", "never", "--interactive", "--network", "none", "--ipc", "private",
                   "--read-only", "--tmpfs", f"/tmp:{TMP}", "--cap-drop", "ALL",
                   "--security-opt", SECURITY[0], "--user", UID, "--workdir", "/tmp",
                   "--pids-limit", "128", "--cpus", "2", "--memory", str(MEMORY),
                   "--memory-swap", str(MEMORY), "--log-driver", "none", "--no-healthcheck",
                   "--ulimit", "core=0:0", "--entrypoint", entrypoint]
        for key, value in ENV.items():
            options.extend(("--env", f"{key}={value}"))
        raw = subprocess.check_output([*prefix, "create", *options, image, *command], env=env, timeout=20)
        container = raw.decode("ascii").strip()
        require(re.fullmatch(r"[0-9a-f]{64}", container) is not None, "missing container identity")
        try:
            raw = subprocess.check_output([*prefix, "container", "inspect", container], env=env, timeout=20)
            [created] = parse(raw)
            require(created["Id"] == container, "container identity mismatch")
            check_created(created, image, entrypoint, command)
            result = attach([*prefix, "start", "--attach", "--interactive", container], payload, env, timeout)
        finally:
            subprocess.run([*prefix, "rm", "--force", container], env=env, timeout=20, check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return result, container


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--docker", type=Path)
    parser.add_argument("--review", type=Path)
    parser.add_argument("--from-preflight", type=Path, help="emit an audited S00 judge request without executing it")
    parser.add_argument("--fixture", type=int, help="one-based fixture index for --from-preflight")
    args = parser.parse_args()
    if args.from_preflight is not None:
        require(args.docker is None and args.review is None, "export mode does not run a container")
        rows = audit(args.from_preflight)
        require(args.fixture is not None and 1 <= args.fixture <= len(rows), "invalid preflight fixture index")
        row = rows[args.fixture - 1]
        require(row["status"] == "completed", "only completed preflight sources can be reviewed")
        files = row["files"]
        sys.stdout.buffer.write(canonical({"kind": "judge_submission", "task": FIXTURE_TASK, "arm": row["arm"],
                                           "files": files, "submission_sha256": digest(canonical(files))}))
        return
    require(args.docker is not None and args.review is not None and args.fixture is None, "Docker and review required")
    require(args.review.is_file() and not args.review.is_symlink() and 0 < args.review.stat().st_size <= 65536,
            "invalid review receipt file")
    review = parse(args.review.read_bytes())
    require(isinstance(review, dict) and set(review) == {"image", "revision", "submission_sha256",
                                                         "containment_review", "source_review"}, "invalid review receipt")
    require(re.fullmatch(r"[0-9a-f]{40}", review["revision"]) is not None and
            all(isinstance(review[k], str) and 0 < len(review[k].strip()) <= 1024
                for k in ("containment_review", "source_review")), "missing immutable revision or external reviews")
    payload = sys.stdin.buffer.read(MAX_RESPONSE + 1)
    require(len(payload) <= MAX_RESPONSE, "submission envelope exceeds input limit")
    request = parse(payload)
    require(isinstance(request, dict) and set(request) == {"kind", "task", "arm", "submission_sha256", "files"}
            and request["kind"] == "judge_submission" and request["task"] == FIXTURE_TASK
            and request["arm"] in ("conventional", "lean", "proofscript"), "only S00 preflight is enabled")
    files = request["files"]
    names = {"solution.c"} if request["arm"] == "conventional" else {"Trial.lean", "TrialProof.lean"}
    require(isinstance(files, dict) and set(files) == names and
            all(isinstance(body, str) and 0 < len(body.encode()) <= MAX_FILE for body in files.values()),
            "invalid file inventory")
    require(review["submission_sha256"] == request["submission_sha256"] == digest(canonical(files)),
            "source review does not cover this submission")
    review_text = canonical(review).decode("ascii")
    raw, container = run_container(args.docker, review["image"], "/usr/bin/python3",
                                   ["-c", BOOTSTRAP, review["revision"], review_text],
                                   canonical(request), MAX_SECONDS)
    row = judge_response(parse(raw), request, files)
    observed = parse(row["judge_evidence"])
    require(row["isolation_evidence"] == review_text and observed["revision"] == review["revision"] and
            observed["submission_sha256"] == request["submission_sha256"], "judge evidence binding mismatch")
    row["isolation_evidence"] = canonical({"review": review, "container_id": container,
                                          "launcher_sha256": digest(Path(__file__).read_bytes())}).decode("ascii")
    sys.stdout.buffer.write(canonical(row))


if __name__ == "__main__":
    try:
        main()
    except (StudyError, OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as error:
        print(f"I1D_ISOLATION_BLOCKED {error}", file=sys.stderr)
        sys.exit(2)
