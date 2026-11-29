from datetime import UTC, datetime, timedelta
from zoneinfo import ZoneInfo

from kumo.data.candle import Candle
from kumo.data.resample import resample_4h

NEW_YORK = ZoneInfo("America/New_York")


def hourly(first: datetime, count: int) -> list[Candle]:
    return [
        Candle((first + timedelta(hours=i)).astimezone(UTC), 10 + i, 20 + i, 5 + i, 11 + i, 100)
        for i in range(count)
    ]


def test_aggregates_ohlcv() -> None:
    bars = resample_4h(hourly(datetime(2024, 1, 2, 18, tzinfo=NEW_YORK), 4))
    assert bars == [
        Candle(datetime(2024, 1, 2, 18, tzinfo=NEW_YORK).astimezone(UTC), 10, 23, 5, 14, 400)
    ]


def test_anchors_to_18_new_york_in_winter_and_summer() -> None:
    for month in (1, 7):
        first = datetime(2024, month, 2, 19, tzinfo=NEW_YORK)  # starts mid-bucket
        starts = [bar.ts.astimezone(NEW_YORK).hour for bar in resample_4h(hourly(first, 9))]
        assert starts == [18, 22, 2]


def test_partial_bucket_after_gap() -> None:
    # 1h bar at 17:00 is missing (daily break), so the 14:00 bucket holds 3 bars.
    bars = hourly(datetime(2024, 1, 3, 14, tzinfo=NEW_YORK), 3)
    assert resample_4h(bars)[0].volume == 300
