#!/usr/bin/env bash
set -euo pipefail
git init -q "$3"
git -C "$3" remote add origin "$1"
git -C "$3" fetch --depth=1 origin "$2"
git -C "$3" checkout --detach FETCH_HEAD
test "$(git -C "$3" rev-parse HEAD)" = "$2"
git -C "$3" log -1 --format='%H %s'
