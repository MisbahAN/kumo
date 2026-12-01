"""High-impact US news releases. TJR does not trade those days (docs/STRATEGY_TJR.md 3).

Dates read 2026-11-30:
- CPI, jobs report, PPI: alfred.stlouisfed.org/release/downloaddates
  (release ids 10, 50, 46), txt format.
- Fed decisions (second day of each FOMC meeting):
  federalreserve.gov/monetarypolicy/fomccalendars.htm

Release clock times are New York: BLS reports at 08:30; the Fed statement at 14:00
with its press conference after.

To extend: add the new dates and move COVERED_THROUGH.
"""

from datetime import date, datetime, time, timedelta
from typing import NamedTuple

from kumo.data.resample import NEW_YORK

# Days after this have not been checked, so results must say they are unfiltered.
COVERED_THROUGH = date(2026, 11, 30)


class Release(NamedTuple):
    name: str
    start: datetime
    end: datetime  # how long the chart marks it: the first reaction, not just the instant


_BLS = (time(8, 30), timedelta(minutes=30))
_FED = (time(14), timedelta(minutes=90))

_YEAR_2026 = {
    "CPI": (_BLS, "01-13 02-13 03-11 04-10 05-12 06-10 07-14 08-12 09-11 10-14 11-10"),
    "Jobs report": (_BLS, "01-09 02-11 03-06 04-03 05-08 06-05 07-02 08-07 09-04 10-02 11-06"),
    "PPI": (_BLS, "01-14 01-30 02-27 03-18 04-14 05-13 06-11 07-15 08-13 09-10 10-15 11-13"),
    "Fed decision": (_FED, "01-28 03-18 04-29 06-17 07-29 09-16 10-28 12-09"),
}


def _releases() -> list[Release]:
    found = []
    for name, ((clock, length), days) in _YEAR_2026.items():
        for day in days.split():
            start = datetime.combine(date.fromisoformat(f"2026-{day}"), clock, NEW_YORK)
            found.append(Release(name, start, start + length))
    return sorted(found, key=lambda release: release.start)


RELEASES = _releases()
NEWS_DAYS = frozenset(release.start.date() for release in RELEASES)
