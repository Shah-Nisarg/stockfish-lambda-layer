# Stockfish on AWS Lambda

A ready-made Lambda layer with the **Stockfish 19** chess engine and **python-chess**, so a Python
function can analyse chess positions with three lines of code. No containers, no build step.

```
arn:aws:lambda:us-east-1:111430522649:layer:stockfish-19-python:2
```

This layer is public: any AWS account can add it to a function in **us-east-1**. For other regions,
build and publish your own copy (below; it takes a few minutes).

The older Stockfish 17.1 layer (`...:layer:stockfish-17-python:1`) stays available; see release
[v17.1-1](https://github.com/Shah-Nisarg/stockfish-lambda-layer/releases/tag/v17.1-1).

It powers [chess.tinyapps.link](https://chess.tinyapps.link), a free connector that lets Claude
explain chess positions using Stockfish.

## What's in the layer

| Path | Contents |
|---|---|
| `/opt/bin/stockfish` | Official `stockfish-linux-x86-64-universal` build of [sf_19](https://github.com/official-stockfish/Stockfish/releases/tag/sf_19), unmodified, neural network built in. It picks the best code for the CPU at start |
| `/opt/python/chess` | [python-chess](https://github.com/niklasf/python-chess) 1.11.2 (`import chess`) |
| `/opt/licenses` | GPL-3.0 licence texts for both |

- **Runtimes:** python3.12, python3.13. The binary doesn't run on the Amazon Linux 2 runtimes (python3.11 and older).
- **Architecture:** the published layer is x86_64 only. You can build an arm64 one yourself (below).
- **Size:** about 81 MB zipped, 104 MB unzipped. That leaves room under Lambda's 250 MB limit.

## Use it

```python
import os
import chess, chess.engine

engine = chess.engine.SimpleEngine.popen_uci("/opt/bin/stockfish")   # start once, reuse while warm
engine.configure({"Threads": os.cpu_count(), "Hash": 128})

def lambda_handler(event, context):
    board = chess.Board("2rq1rk1/pp1nbbpp/4Q3/P2p4/3P1p2/2PB2B1/1P1N1PPP/R4RK1 w - - 0 17")
    info = engine.analyse(board, chess.engine.Limit(time=5), multipv=3)
    return [(str(i["score"].white()), board.variation_san(i["pv"][:8])) for i in info]
```

A complete example (function URL, SAM template) is in [`example/`](example/).

### Memory and speed
Lambda gives about one vCPU per 1,769 MB of memory. Set `Threads` to `os.cpu_count()`, and always
pass a `time` limit so a search can't run past your function timeout.

### Performance notes
Our measurements on Lambda in December 2026, at 5,307 MB (3 vCPUs):

- With 3 lines, Stockfish 19 searches about 1.3 million nodes/s on x86_64, against about 0.9 million on
  Graviton (arm64). x86_64 was faster for us.
- In the same time, Stockfish 19 reaches a lower nominal depth than 17.1 but picks moves at least as
  well. Limit searches by time, not by a depth tuned for an older version.
- The first engine start on a cold container takes about 1.7 seconds, so start the engine while the
  function starts (as the example does).
- Memory above about 5,300 MB added little speed for a single search.

### Cost
At 3008 MB, a 5-second analysis uses about 15 GB-seconds, roughly $0.00025. The Lambda free tier
(400,000 GB-seconds a month) covers about 27,000 such analyses.

## Build and publish your own copy

```sh
./build_layer.sh                                  # downloads Stockfish, checks its SHA-256, builds the zip
./publish_layer.sh my-bucket-in-eu-west-1 eu-west-1           # private to your account
./publish_layer.sh my-bucket-in-eu-west-1 eu-west-1 --public  # usable by any AWS account
```

`build_layer.sh` runs on macOS or Linux, with no Docker needed, because both components ship ready to
run. `ARCH=arm64` in front of either script builds or publishes the official Linux ARM build instead
(as `stockfish-19-python-arm64`; about 80 MB zipped, 101 MB unzipped). To use another Stockfish release,
change `SF_TAG`, the asset names and their SHA-256 values at the top of `build_layer.sh`, and the
version in `publish_layer.sh`.

## Licences
Stockfish and python-chess are GPL-3.0. The layer redistributes them unmodified, with their licence
texts and links to the exact source (above). Your function talks to Stockfish as a separate
program, over the UCI protocol. Calling a GPL program that way is generally treated as separate from
your own code. If you redistribute the binary yourself (for example, by sharing your own copy of this
layer), the GPL applies to that copy: ship the licence text and point to the source, as this layer does.
This is not legal advice.

The scripts in this repository are MIT licensed (see `LICENSE`). This project isn't affiliated with the
Stockfish project.
