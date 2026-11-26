#!/bin/bash
# Build the Stockfish + python-chess Lambda layer zip.
#   /opt/bin/stockfish  - official Stockfish 17.1 Linux build (x86-64-avx2), unmodified
#   /opt/python/chess   - python-chess, importable from Python functions
# Needs: curl, tar, zip, shasum, and pip or uv. Runs on macOS or Linux; no Docker needed.
# Output: build/stockfish-python-layer.zip
set -euo pipefail
cd "$(dirname "$0")"

SF_TAG=sf_17.1
SF_ASSET=stockfish-ubuntu-x86-64-avx2
SF_SHA256=09e953222dbe80aaea5c33dab265413b295cb8376418445c877708c61e31987d
CHESS_VERSION=1.11.2

mkdir -p dl
if [ ! -f "dl/$SF_ASSET.tar" ]; then
  curl -fL --retry 5 -C - -o "dl/$SF_ASSET.tar" \
    "https://github.com/official-stockfish/Stockfish/releases/download/$SF_TAG/$SF_ASSET.tar"
fi
echo "$SF_SHA256  dl/$SF_ASSET.tar" | shasum -a 256 -c -

rm -rf build/layer && mkdir -p build/layer/bin build/layer/python build/layer/licenses
tar -xOf "dl/$SF_ASSET.tar" "stockfish/$SF_ASSET" > build/layer/bin/stockfish
chmod 755 build/layer/bin/stockfish
tar -xOf "dl/$SF_ASSET.tar" stockfish/Copying.txt > build/layer/licenses/STOCKFISH-COPYING.txt

if command -v uv >/dev/null; then
  uv pip install --quiet --no-deps --target build/layer/python "chess==$CHESS_VERSION"
else
  python3 -m pip install --quiet --no-deps --target build/layer/python "chess==$CHESS_VERSION"
fi
find build/layer/python -name '__pycache__' -prune -exec rm -rf {} +
cp build/layer/python/chess-*.dist-info/licenses/LICENSE.txt build/layer/licenses/PYTHON-CHESS-LICENSE.txt 2>/dev/null \
  || curl -fsL -o build/layer/licenses/PYTHON-CHESS-LICENSE.txt https://raw.githubusercontent.com/niklasf/python-chess/v$CHESS_VERSION/LICENSE.txt
cp LAYER-README.md build/layer/README.md

(cd build/layer && rm -f ../stockfish-python-layer.zip && zip -qr9X ../stockfish-python-layer.zip .)
ls -la build/stockfish-python-layer.zip
