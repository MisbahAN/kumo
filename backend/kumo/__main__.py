import argparse
import json
import secrets
import socket
import sys
import threading

import uvicorn

from kumo.api.app import create_app
from kumo.data.cache import CandleCache
from kumo.data.cached_source import CachedSource
from kumo.data.candle import Timeframe
from kumo.data.news_sentiment import NewsSentiment, SentimentStore
from kumo.data.yfinance_source import YFinanceSource


def open_source(db: str) -> CachedSource:
    return CachedSource(YFinanceSource(), CandleCache(db))


def top_up(source: CachedSource, symbols: list[str]) -> int:
    """Save every timeframe of each symbol; returns how many failed. 4h comes from 1h."""
    failed = 0
    for symbol in symbols:
        for timeframe in Timeframe:
            if timeframe is Timeframe.H4:
                continue
            try:
                source.top_up(symbol, timeframe)
            except Exception as error:
                print(f"{symbol} {timeframe}: {error}", file=sys.stderr)
                failed += 1
    return failed


def serve(db: str, exit_on_stdin_close: bool) -> None:
    token = secrets.token_urlsafe(32)
    sock = socket.socket()
    sock.bind(("127.0.0.1", 0))  # the OS picks a free port; passing the socket avoids a race
    print(json.dumps({"port": sock.getsockname()[1], "token": token}), flush=True)
    news = NewsSentiment(SentimentStore(db))
    app = create_app(token, lambda: open_source(db), sentiment=news)
    server = uvicorn.Server(uvicorn.Config(app))
    if exit_on_stdin_close:
        # The app holds the other end, so EOF means it is gone, even after a crash.
        def watch() -> None:
            sys.stdin.buffer.read()
            server.should_exit = True

        threading.Thread(target=watch, daemon=True).start()
    server.run(sockets=[sock])


def main() -> None:
    parser = argparse.ArgumentParser(prog="kumo")
    commands = parser.add_subparsers(dest="command", required=True)
    serve_parser = commands.add_parser("serve", help="run the API; prints its port and token")
    serve_parser.add_argument("--exit-on-stdin-close", action="store_true")
    top_up_parser = commands.add_parser("top-up", help="save new candles for these symbols")
    for command in (serve_parser, top_up_parser):
        command.add_argument("--db", required=True, help="path of the SQLite candle cache")
    top_up_parser.add_argument("symbols", nargs="+")
    args = parser.parse_args()
    if args.command == "serve":
        serve(args.db, args.exit_on_stdin_close)
    else:
        sys.exit(1 if top_up(open_source(args.db), args.symbols) else 0)


if __name__ == "__main__":
    main()
