#!/usr/bin/env bash
# Research-only, isolated clone; no dependency installation in active ProofScript.
set -uo pipefail
kind="$1"
root="$(cd "$(dirname "$0")/../.." && pwd)"
probe="$root/experiments/i1a"
out="$root/i1a-evidence/$kind"
mkdir -p "$out"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
status="$out/status.tsv"
step() {
  local name="$1"; shift
  echo "I1A_START $kind $name"
  local start=$SECONDS rc=0
  timeout 240 "$@" >"$out/$name.log" 2>&1 || rc=$?
  printf '%s\t%s\t%s\n' "$name" "$rc" "$((SECONDS-start))" >>"$status"
  tail -n 25 "$out/$name.log"
  grep -E "^(PS_ARTIFACT |I1A_|MICROC_TEXT |.*depends on axioms:|.*does not depend on any axioms)" "$out/$name.log" | head -n 80 || true
  echo "I1A_STEP $kind $name exit=$rc seconds=$((SECONDS-start))"
  return "$rc"
}
clone_pin() {
  local url="$1" sha="$2" dir="$3"
  git init -q "$dir" && git -C "$dir" remote add origin "$url" &&
  git -C "$dir" fetch --depth=1 origin "$sha" &&
  git -C "$dir" checkout --detach FETCH_HEAD &&
  test "$(git -C "$dir" rev-parse HEAD)" = "$sha"
}
# external repos are reviewed research inputs, no secrets/write token.
install_pin() { elan toolchain install "$(cat lean-toolchain)" && lean --version; }
case "$kind" in
lean)
  cd "$scratch"
  cp "$probe/"{Rules,LeanProofs,LeanProbe,VCGen}.lean .
  export LEAN_PATH="$scratch"
  step toolchain elan toolchain install leanprover/lean4:v4.36.0 || exit 1
  elan override set leanprover/lean4:v4.36.0
  step source lean -o Rules.olean Rules.lean || exit 1
  step proof lean -o LeanProofs.olean LeanProofs.lean || exit 1
  step interpreted lean --run LeanProbe.lean || exit 1
  step oracle python3 "$probe/compare.py" compare "$out/interpreted.log" || exit 1
  # Stock Lean C generation uses Lean runtime and is not standalone portable C.
  step c_emit lean -c Rules.c Rules.lean || exit 1
  step c_size wc -c Rules.c
  cp Rules.c "$out/Rules.c"
  step vcgen lean VCGen.lean || exit 1
  cd "$root"
  step reference_build lake build || exit 1
  step reference_probe lake env bash -c 'export LEAN_PATH="$1:$LEAN_PATH"; lean --run "$2" "$3"' _ "$scratch" "$probe/PSProbe.lean" "$out/ps" || exit 1
  step reference_oracle python3 "$probe/compare.py" compare "$out/reference_probe.log" || exit 1
  step reference_runtime python3 "$probe/ps_runtime.py" "$out/ps" || exit 1
  ;;
peregrine)
  step clone bash "$probe/clone.sh" https://github.com/peregrine-project/lean-to-lambdabox.git baa1fb64c6db3a39edb5c3b00a007727699640e2 "$scratch/src" || exit 0
  cd "$scratch/src"
  step toolchain elan toolchain install "$(cat lean-toolchain)" || exit 0
  step build lake build || exit 0
  cp "$probe/"{Rules,PeregrineProbe}.lean .
  export LEAN_PATH="$scratch/src"
  step source lake env lean -o Rules.olean Rules.lean || exit 0
  step erase lake env lean PeregrineProbe.lean || exit 0
  for file in add sub below debit permit share; do
    test -s "$file.ast" || { echo "I1A_MISSING $file.ast"; exit 1; }
    wc -c "$file.ast" "$file.ast.inlinings" 2>/dev/null || true
    cp "$file.ast" "$out/"
    if test -f "$file.ast.inlinings"; then cp "$file.ast.inlinings" "$out/"; fi
  done
  echo "I1A_PEREGRINE_ERASE_PASS six ordinary declarations; no backend theorem or runtime claim"
  ;;
trust)
  step clone bash "$probe/clone.sh" https://github.com/lambdaclass/trust-lean.git aaf67f6ce98690042318f90573c2b3077b88123b "$scratch/src" || exit 0
  cd "$scratch/src"
  step toolchain elan toolchain install "$(cat lean-toolchain)" || exit 0
  step deps lake exe cache get || true
  step agreement_build lake build TrustLean.MicroC.UnsignedAgreement TrustLean.MicroC.Parser || echo "I1A_TRUST_AGREEMENT_BLOCKED; continue distinct model-only experiment"
  step model_build lake build TrustLean.MicroC.UnsignedEval TrustLean.MicroC.Parser || exit 0
  cp "$probe/TrustProbe.lean" .
  step probe lake env lean --run TrustProbe.lean || exit 0
  step oracle python3 "$probe/compare.py" compare "$out/probe.log" || exit 1
  ;;
veir)
  step clone bash "$probe/clone.sh" https://github.com/opencompl/veir.git bcf4de6aec05532f833366bab26219d4e177d577 "$scratch/src" || exit 0
  cd "$scratch/src"
  step toolchain elan toolchain install "$(cat lean-toolchain)" || exit 0
  step gmp pkg-config --modversion gmp || exit 0
  step build lake build veir-interpret
  rc=$?
  if test "$rc" = 124; then
    echo "I1A_VEIR_RESUME after recorded first build timeout"
    step build_resume lake build veir-interpret || exit 0
  elif test "$rc" != 0; then exit 0; fi
  python3 "$probe/compare.py" generate-veir > "$out/matched.mlir"
  step probe .lake/build/bin/veir-interpret "$out/matched.mlir" || exit 0
  step oracle python3 "$probe/compare.py" compare-veir "$out/probe.log" || exit 1
  ;;
peregrine-middle)
  step clone bash "$probe/clone.sh" https://github.com/peregrine-project/peregrine-tool.git a08e1f72ff87e096ccfd3bc1a79ad0f438ef3270 "$scratch/src" || exit 0
  cd "$scratch/src"
  # Bounded genuine dependency/build attempt; no unpinned binary substituted.
  export OPAMROOT="$scratch/opam"
  step opam opam --version || exit 0
  step init opam init --bare --disable-sandboxing -y || exit 0
  step switch opam switch create i1a ocaml-base-compiler.4.14.2 -y || exit 0
  step repo opam repo add rocq-released https://rocq-prover.org/opam/released -y || exit 0
  step clang clang --version || exit 0
  if test -d .github/opam-overlay; then
    step overlay opam repo add peregrine-overlay .github/opam-overlay --rank=1 -y || exit 0
  fi
  step deps opam install . --deps-only -y || exit 0
  step build opam exec -- make -j2 || exit 0
  step cli opam exec -- dune exec peregrine -- --help || exit 0
  echo "I1A_PEREGRINE_MIDDLE_CLI_PASS; no matched backend execution claim"
  ;;
esac
