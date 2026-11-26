"""Minimal Lambda function using the Stockfish layer.

POST {"fen": "...", "depth": 18, "lines": 3} to the function URL; get back the best lines in SAN.
"""
import json
import os

import chess
import chess.engine

_engine = None


def engine():
    # Keep one engine process alive across warm invocations.
    global _engine
    if _engine is None:
        _engine = chess.engine.SimpleEngine.popen_uci("/opt/bin/stockfish")
        _engine.configure({"Threads": os.cpu_count() or 1, "Hash": 128})
    return _engine


def lambda_handler(event, context):
    body = json.loads(event.get("body") or "{}")
    try:
        board = chess.Board(body.get("fen") or chess.STARTING_FEN)
    except ValueError as e:
        return {"statusCode": 400, "body": json.dumps({"error": str(e)})}
    depth = max(1, min(int(body.get("depth", 18)), 24))
    lines = max(1, min(int(body.get("lines", 3)), 5))
    infos = engine().analyse(board, chess.engine.Limit(depth=depth, time=20), multipv=lines)
    result = [{
        "score_white": str(info["score"].white()),
        "line": board.variation_san(info.get("pv", [])[:12]),
    } for info in infos]
    return {"statusCode": 200, "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"fen": board.fen(), "depth": infos[0].get("depth"), "lines": result})}
