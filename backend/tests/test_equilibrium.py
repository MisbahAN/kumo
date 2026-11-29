from kumo.detectors.equilibrium import Equilibrium, find_equilibria
from tests.candles import candles
from tests.test_order_blocks import BASE, BREAK, LEG, Row, mirror

# Sweep bar 8 (low 6.5), break bar 9 (high 15): range 6.5-15.
SETUP = BASE + LEG + [BREAK]


def equilibria(rows: list[Row]) -> list[Equilibrium]:
    return find_equilibria(candles(*rows), tolerance=0, rule="fractal")


def test_range_runs_from_the_sweep_to_the_break_high() -> None:
    (found,) = equilibria(SETUP)
    assert found == Equilibrium(9, "up", 6.5, 15)
    assert found.price == 10.75


def test_new_high_re_measures_and_a_lower_high_does_not() -> None:
    rows = SETUP + [(14, 14.8, 14, 14.5), (15, 16, 14, 15.5)]
    assert [e.index for e in equilibria(rows)] == [9, 11]
    assert equilibria(rows)[-1] == Equilibrium(11, "up", 6.5, 16)


def test_bearish_mirror_uses_premium_range() -> None:
    (found,) = equilibria(mirror(SETUP))
    assert found == Equilibrium(9, "down", 85, 93.5)
    assert found.price == 89.25


def test_no_sweep_no_range() -> None:
    assert equilibria(BASE + [(11, 15, 10.5, 14.5)]) == []
