import json
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

import pytest

from kumo.__main__ import top_up
from kumo.data.candle import Timeframe


class FakeSource:
    def __init__(self) -> None:
        self.topped_up: list[tuple[str, Timeframe]] = []

    def top_up(self, symbol: str, timeframe: Timeframe) -> None:
        if symbol == "BAD":
            raise RuntimeError("yahoo down")
        self.topped_up.append((symbol, timeframe))


def test_top_up_skips_4h_and_counts_failures() -> None:
    source = FakeSource()
    failed = top_up(source, ["NVDA", "BAD"])
    assert failed == len(Timeframe) - 1
    assert len(source.topped_up) == len(Timeframe) - 1
    assert ("NVDA", Timeframe.H4) not in source.topped_up


def test_serve_prints_port_and_token_and_checks_the_token(tmp_path: Path) -> None:
    process = subprocess.Popen(
        [sys.executable, "-m", "kumo", "serve", "--db", str(tmp_path / "c.sqlite")],
        stdout=subprocess.PIPE,
        text=True,
    )
    try:
        info = json.loads(process.stdout.readline())
        url = f"http://127.0.0.1:{info['port']}/health"
        authed = urllib.request.Request(url, headers={"X-Kumo-Token": info["token"]})
        for _ in range(50):  # the port is bound before uvicorn is listening
            try:
                assert urllib.request.urlopen(authed).status == 200
                break
            except urllib.error.URLError:
                time.sleep(0.1)
        else:
            pytest.fail("server never answered")
        with pytest.raises(urllib.error.HTTPError) as rejected:
            urllib.request.urlopen(url)
        assert rejected.value.code == 401
    finally:
        process.terminate()
        process.wait()


def test_serve_exits_when_stdin_closes(tmp_path: Path) -> None:
    db = str(tmp_path / "c.sqlite")
    process = subprocess.Popen(
        [sys.executable, "-m", "kumo", "serve", "--db", db, "--exit-on-stdin-close"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        text=True,
    )
    try:
        process.stdout.readline()
        process.stdin.close()
        assert process.wait(timeout=10) == 0
    finally:
        process.kill()
