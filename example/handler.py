"""Minimal Lambda function using the Stockfish layer.

POST {"fen": "...", "seconds": 5, "lines": 3} to the function URL; get back the best lines in SAN.
"""
import json
import os

import chess
import chess.engine


def start_engine():
    engine = chess.engine.SimpleEngine.popen_uci("/opt/bin/stockfish")
    engine.configure({"Threads": os.cpu_count() or 1, "Hash": 128})
    engine.ping()
    return engine


# Started while the function starts, and kept alive across warm invocations.
ENGINE = start_engine()


def lambda_handler(event, context):
    body = json.loads(event.get("body") or "{}")
    try:
        board = chess.Board(body.get("fen") or chess.STARTING_FEN)
    except ValueError as e:
        return {"statusCode": 400, "body": json.dumps({"error": str(e)})}
    seconds = max(0.1, min(float(body.get("seconds", 5)), 20))
    lines = max(1, min(int(body.get("lines", 3)), 5))
    infos = ENGINE.analyse(board, chess.engine.Limit(time=seconds), multipv=lines)
    result = [{
        "score_white": str(info["score"].white()),
        "line": board.variation_san(info.get("pv", [])[:12]),
    } for info in infos]
    return {"statusCode": 200, "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"fen": board.fen(), "depth": infos[0].get("depth"), "lines": result})}
