"""High-impact US news days, which TJR does not trade (docs/STRATEGY_TJR.md section 3).

Sources, read 2026-11-30:
- CPI, jobs report, PPI release dates: alfred.stlouisfed.org/release/downloaddates
  (release ids 10, 50, 46), txt format.
- FOMC statement days (second day of each meeting):
  federalreserve.gov/monetarypolicy/fomccalendars.htm

To extend: add the new dates and move COVERED_THROUGH.
"""

from datetime import date

# Days after this have not been checked, so results must say they are unfiltered.
COVERED_THROUGH = date(2026, 11, 30)

_YEAR_2026 = {
    "cpi": "01-13 02-13 03-11 04-10 05-12 06-10 07-14 08-12 09-11 10-14 11-10",
    "jobs": "01-09 02-11 03-06 04-03 05-08 06-05 07-02 08-07 09-04 10-02 11-06",
    "ppi": "01-14 01-30 02-27 03-18 04-14 05-13 06-11 07-15 08-13 09-10 10-15 11-13",
    "fomc": "01-28 03-18 04-29 06-17 07-29 09-16 10-28 12-09",
}

NEWS_DAYS = frozenset(
    date.fromisoformat(f"2026-{day}") for days in _YEAR_2026.values() for day in days.split()
)
