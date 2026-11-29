from datetime import UTC, datetime

from kumo.data.candle import Candle, CandleSource, Timeframe


class FakeSource:
    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        return [Candle(start, 1, 2, 0.5, 1.5, 10)]


def test_timeframes_match_scope() -> None:
    assert [t.value for t in Timeframe] == ["1m", "5m", "15m", "1h", "4h", "1D", "1W", "1M"]


def test_fake_source_satisfies_protocol() -> None:
    source: CandleSource = FakeSource()
    start = datetime(2024, 1, 2, tzinfo=UTC)
    (candle,) = source.fetch("NVDA", Timeframe.D1, start, start)
    assert candle.ts == start and candle.close == 1.5
