from datetime import time
from typing import Literal

from fastapi import Query

from kumo.detectors.swings import SwingRule
from kumo.strategy.tjr import Rules


def rules_query(
    window_end: time = time(11),
    stop_buffer_ticks: float = Query(2, ge=0),
    min_reward_to_risk: float = Query(1.0, ge=0),
    max_trades_per_day: int = Query(1, ge=1, le=5),
    order_block_zone: Literal["leg", "wick_to_body"] = "leg",
    swing_rule: SwingRule = "two_candle",
) -> Rules:
    """The strategy parameters `/setups` and `/backtest` share."""
    return Rules(
        window_end,
        stop_buffer_ticks,
        min_reward_to_risk,
        max_trades_per_day,
        order_block_zone,
        swing_rule,
    )
