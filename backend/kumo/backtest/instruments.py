from typing import NamedTuple


class Instrument(NamedTuple):
    tick: float  # smallest price step
    point_value: float  # dollars per 1.0 of price, per contract or share
    paid_in_full: bool = False  # bought with cash, so the balance limits the size


SHARE = Instrument(0.01, 1, paid_in_full=True)
FUTURES = {
    "ES=F": Instrument(0.25, 50),
    "NQ=F": Instrument(0.25, 20),
    "YM=F": Instrument(1.0, 5),
    "RTY=F": Instrument(0.1, 50),
    "MES=F": Instrument(0.25, 5),
    "MNQ=F": Instrument(0.25, 2),
    "GC=F": Instrument(0.1, 100),
    "CL=F": Instrument(0.01, 1000),
}


def instrument(symbol: str) -> Instrument:
    """Contract details. An unlisted future is refused: guessing its value would fake results."""
    if symbol in FUTURES:
        return FUTURES[symbol]
    if symbol.endswith(("=F", "=X")):
        raise ValueError(f"no contract details for {symbol}")
    return SHARE
