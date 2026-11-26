# Stockfish 17.1 + python-chess Lambda layer

A public AWS Lambda layer with the Stockfish 17.1 chess engine (neural networks built in) and
python-chess 1.11.2.

- `/opt/bin/stockfish`: official `stockfish-ubuntu-x86-64-avx2` build of `sf_17.1`, unmodified.
- `/opt/python/chess`: python-chess 1.11.2, which is importable as `import chess` from Python functions.

Runtimes: python3.12 and python3.13 on x86_64. The binary needs glibc 2.34, so it does not run on
the Amazon Linux 2 runtimes (python3.11 and older).

```python
import chess, chess.engine
engine = chess.engine.SimpleEngine.popen_uci("/opt/bin/stockfish")
engine.configure({"Threads": 2, "Hash": 256})
info = engine.analyse(chess.Board(), chess.engine.Limit(depth=20))
print(info["score"], info["pv"])
```

Lambda gives 1 vCPU per 1,769 MB of memory. Set `Threads` to `os.cpu_count()` and allow about 2 GB
or more for useful depth.

## Licences
Both components are GPL-3.0 and are redistributed unmodified. Their licence texts are in `licenses/`.
- Stockfish source: https://github.com/official-stockfish/Stockfish/tree/sf_17.1
- python-chess source: https://github.com/niklasf/python-chess/tree/v1.11.2

This layer is provided as is, with no warranty. It is not affiliated with the Stockfish project.
