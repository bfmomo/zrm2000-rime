#!/usr/bin/env bash
set -euo pipefail
# zrm2000 mira 测试入口（WSL / Linux）。
# 用法: MIRA=/path/to/mira-rime1.13.1-lua5.4 bash tests/run-tests.sh
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
MIRA=${MIRA:-mira}
CACHE=${MIRA_CACHE:-$ROOT/tests/.cache}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
# 用符号链接拼出一个临时 source_dir：仓库运行文件 + fixture/default.yaml
for f in "$ROOT"/*.yaml "$ROOT"/*.txt "$ROOT"/*.lua "$ROOT"/*.gram; do
  [ -e "$f" ] || continue
  case "$(basename "$f")" in *.custom.yaml) continue;; esac  # default.custom.yaml would override our fixture schema_list
  ln -s "$f" "$TMP/$(basename "$f")"
done
ln -s "$ROOT/lua" "$TMP/lua"
if [ -d /usr/share/opencc ]; then ln -s /usr/share/opencc "$TMP/opencc"; fi
mkdir -p "$TMP/tests"
cp "$ROOT"/tests/*.test.yaml "$TMP/tests/"
cp "$ROOT/tests/fixture/default.yaml" "$TMP/default.yaml"
cd "$TMP"
if [ "$#" -eq 0 ]; then set -- tests/*.test.yaml; fi
rc=0
for spec in "$@"; do
  echo "=== $spec ==="
  "$MIRA" -C "$CACHE" "$spec" || rc=1
done
exit "$rc"
