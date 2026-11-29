from datetime import UTC, datetime, timedelta

from kumo.data.candle import Candle

START = datetime(2024, 1, 2, tzinfo=UTC)


def candles(*rows: tuple[float, ...], step: timedelta = timedelta(hours=1)) -> list[Candle]:
    """Hand-built bars. Rows are (open, high, low, close), or (high, low) for flat bodies."""
    result = []
    for i, row in enumerate(rows):
        if len(row) == 2:
            high, low = row
            row = ((high + low) / 2, high, low, (high + low) / 2)
        result.append(Candle(START + i * step, *row, 100))
    return result
