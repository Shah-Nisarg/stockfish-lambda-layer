#!/bin/bash
# Build the Stockfish + python-chess Lambda layer zip.
#   /opt/bin/stockfish  - official Stockfish 19 Linux build (universal), unmodified
#   /opt/python/chess   - python-chess, importable from Python functions
# Needs: curl, tar, zip, shasum, and pip or uv. Runs on macOS or Linux; no Docker needed.
# Output: build/stockfish-python-layer.zip
#         ARCH=arm64 ./build_layer.sh writes build/stockfish-python-layer-arm64.zip
set -euo pipefail
cd "$(dirname "$0")"

SF_TAG=sf_19
CHESS_VERSION=1.11.2
ARCH=${ARCH:-x86_64}
case "$ARCH" in
  x86_64)
    SF_ASSET=stockfish-linux-x86-64-universal
    SF_SHA256=9defc0d4e55d49c65a6d042f3e571a39fcea499ade6dbe741b53b8c65e03611f
    ZIP=stockfish-python-layer.zip ;;
  arm64)
    SF_ASSET=stockfish-linux-arm64-universal
    SF_SHA256=fe26cfd1d9db4c8af3d21e24d9ff34cacb31c1f940085a7583da11796f2bac01
    ZIP=stockfish-python-layer-arm64.zip ;;
  *) echo "ARCH must be x86_64 or arm64" >&2; exit 1 ;;
esac

mkdir -p dl
if [ ! -f "dl/$SF_ASSET.tar.gz" ]; then
  curl -fL --retry 5 -C - -o "dl/$SF_ASSET.tar.gz" \
    "https://github.com/official-stockfish/Stockfish/releases/download/$SF_TAG/$SF_ASSET.tar.gz"
fi
echo "$SF_SHA256  dl/$SF_ASSET.tar.gz" | shasum -a 256 -c -

rm -rf build/layer && mkdir -p build/layer/bin build/layer/python build/layer/licenses
tar -xOzf "dl/$SF_ASSET.tar.gz" "stockfish/$SF_ASSET" > build/layer/bin/stockfish
chmod 755 build/layer/bin/stockfish
tar -xOzf "dl/$SF_ASSET.tar.gz" stockfish/Copying.txt > build/layer/licenses/STOCKFISH-COPYING.txt

if command -v uv >/dev/null; then
  uv pip install --quiet --no-deps --target build/layer/python "chess==$CHESS_VERSION"
else
  python3 -m pip install --quiet --no-deps --target build/layer/python "chess==$CHESS_VERSION"
fi
find build/layer/python -name '__pycache__' -prune -exec rm -rf {} +
rm -f build/layer/python/.lock   # left behind by uv
cp build/layer/python/chess-*.dist-info/licenses/LICENSE.txt build/layer/licenses/PYTHON-CHESS-LICENSE.txt 2>/dev/null \
  || curl -fsL -o build/layer/licenses/PYTHON-CHESS-LICENSE.txt https://raw.githubusercontent.com/niklasf/python-chess/v$CHESS_VERSION/LICENSE.txt
cp LAYER-README.md build/layer/README.md

(cd build/layer && rm -f "../$ZIP" && zip -qr9X "../$ZIP" . -x '*.lock' '*__pycache__*')
ls -la "build/$ZIP"
