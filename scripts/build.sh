#!/bin/bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
UUID=$(sed -n 's/.*"uuid": *"\([^"]*\)".*/\1/p' "$ROOT/extension/metadata.json")
IMAGE=cpuly-test

docker image inspect "$IMAGE" >/dev/null 2>&1 || docker build -t "$IMAGE" "$ROOT/test"
SRC=$ROOT
command -v cygpath >/dev/null && SRC=$(cygpath -m "$ROOT")
MSYS_NO_PATHCONV=1 docker run --rm -v "$SRC:/src" -w /src "$IMAGE" sh -c "
  glib-compile-schemas --strict --dry-run extension/schemas &&
  mkdir -p dist &&
  gnome-extensions pack extension --extra-source=../data/cpuly.svg --force --out-dir dist"
echo "dist/$UUID.shell-extension.zip"

if [ -d "$ROOT/sharCpu" ]; then
  cp "$ROOT/dist/$UUID.shell-extension.zip" "$ROOT/scripts/install.sh" "$ROOT/sharCpu/"
  echo "copied to sharCpu/"
fi
