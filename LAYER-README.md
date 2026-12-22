# Stockfish 19 + python-chess Lambda layer

A public AWS Lambda layer with the Stockfish 19 chess engine (neural network built in) and
python-chess 1.11.2.

- `/opt/bin/stockfish`: official universal Linux build of `sf_19`, unmodified. It picks the best code
  for the CPU when it starts.
- `/opt/python/chess`: python-chess 1.11.2, which is importable as `import chess` from Python functions.

Runtimes: python3.12 and python3.13. The published layer is x86_64. The binary does not run on the
Amazon Linux 2 runtimes (python3.11 and older).

```python
import os
import chess, chess.engine
engine = chess.engine.SimpleEngine.popen_uci("/opt/bin/stockfish")
engine.configure({"Threads": os.cpu_count(), "Hash": 128})
info = engine.analyse(chess.Board(), chess.engine.Limit(time=5))
print(info["score"], info["pv"])
```

Lambda gives 1 vCPU per 1,769 MB of memory. Set `Threads` to `os.cpu_count()` and allow about 2 GB
or more for useful depth. Limit searches by time.

## Licences
Both components are GPL-3.0 and are redistributed unmodified. Their licence texts are in `licenses/`.
- Stockfish source: https://github.com/official-stockfish/Stockfish/tree/sf_19
- python-chess source: https://github.com/niklasf/python-chess/tree/v1.11.2

This layer is provided as is, with no warranty. It is not affiliated with the Stockfish project.
