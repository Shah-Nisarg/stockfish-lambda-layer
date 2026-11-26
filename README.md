# Stockfish on AWS Lambda

A ready-made Lambda layer with the **Stockfish 17.1** chess engine and **python-chess**, so a Python
function can analyse chess positions with three lines of code. No containers, no build step.

```
arn:aws:lambda:us-east-1:111430522649:layer:stockfish-17-python:1
```

This layer is public: any AWS account can add it to a function in **us-east-1**. For other regions,
build and publish your own copy (below; it takes about two minutes).

It powers [chess.tinyapps.link](https://chess.tinyapps.link), a free connector that lets Claude
explain chess positions using Stockfish.

## What's in the layer

| Path | Contents |
|---|---|
| `/opt/bin/stockfish` | Official `stockfish-ubuntu-x86-64-avx2` build of [sf_17.1](https://github.com/official-stockfish/Stockfish/releases/tag/sf_17.1), unmodified, neural networks built in |
| `/opt/python/chess` | [python-chess](https://github.com/niklasf/python-chess) 1.11.2 (`import chess`) |
| `/opt/licenses` | GPL-3.0 licence texts for both |

- **Runtimes:** python3.12, python3.13. The binary needs glibc 2.34, so the Amazon Linux 2 runtimes (python3.11 and older) won't work.
- **Architecture:** x86_64 only. Stockfish doesn't publish an official Linux ARM build.
- **Size:** about 65 MB zipped, 79 MB unzipped. That leaves room under Lambda's 250 MB limit.

## Use it

```python
import os
import chess, chess.engine

engine = chess.engine.SimpleEngine.popen_uci("/opt/bin/stockfish")   # start once, reuse while warm
engine.configure({"Threads": os.cpu_count(), "Hash": 128})

def lambda_handler(event, context):
    board = chess.Board("2rq1rk1/pp1nbbpp/4Q3/P2p4/3P1p2/2PB2B1/1P1N1PPP/R4RK1 w - - 0 17")
    info = engine.analyse(board, chess.engine.Limit(depth=20, time=20), multipv=3)
    return [(str(i["score"].white()), board.variation_san(i["pv"][:8])) for i in info]
```

A complete example (function URL, SAM template) is in [`example/`](example/).

### Memory and speed
Lambda gives about one vCPU per 1,769 MB of memory. Measured with 3008 MB (about 2 vCPUs) on a sharp
middlegame position: depth 20 in about 3 seconds, depth 22 in about 10 seconds. Set `Threads` to
`os.cpu_count()`, and always pass a `time` limit along with the depth so a search can't run past your
function timeout.

### Cost
At 3008 MB, a 10-second analysis uses about 30 GB-seconds, roughly $0.0005. The Lambda free tier
(400,000 GB-seconds a month) covers about 13,000 such analyses.

## Build and publish your own copy

```sh
./build_layer.sh                                  # downloads Stockfish, checks its SHA-256, builds the zip
./publish_layer.sh my-bucket-in-eu-west-1 eu-west-1           # private to your account
./publish_layer.sh my-bucket-in-eu-west-1 eu-west-1 --public  # usable by any AWS account
```

`build_layer.sh` runs on macOS or Linux, with no Docker needed, because both components ship ready to
run. To use a newer Stockfish release, change `SF_TAG` and `SF_SHA256` at the top of the script.

## Licences
Stockfish and python-chess are GPL-3.0. The layer redistributes them unmodified, with their licence
texts and links to the exact source (above). Your function talks to Stockfish as a separate
program, over the UCI protocol. Calling a GPL program that way is generally treated as separate from
your own code. If you redistribute the binary yourself (for example, by sharing your own copy of this
layer), the GPL applies to that copy: ship the licence text and point to the source, as this layer does.
This is not legal advice.

The scripts in this repository are MIT licensed (see `LICENSE`). This project isn't affiliated with the
Stockfish project.
