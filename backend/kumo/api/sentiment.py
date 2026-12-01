from datetime import UTC, datetime, time

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel

from kumo.data.news_sentiment import search_term

router = APIRouter()


class SentimentDayOut(BaseModel):
    ts: int  # unix seconds of the day's start, UTC
    tone: float
    articles: int


class SentimentOut(BaseModel):
    term: str  # what was searched for
    stale: bool  # GDELT refused; these were stored earlier
    days: list[SentimentDayOut]


# A plain `def` runs on a worker thread: GDELT retries take a while and must not stall charts.
@router.get("/sentiment")
def get_sentiment(request: Request, symbol: str, name: str = "") -> SentimentOut:
    term = search_term(symbol, name)
    try:
        days, stale = request.app.state.sentiment.days(term)
    except Exception as error:
        raise HTTPException(status_code=502, detail="GDELT did not answer") from error
    return SentimentOut(
        term=term,
        stale=stale,
        days=[
            SentimentDayOut(
                ts=int(datetime.combine(d.day, time(), UTC).timestamp()),
                tone=d.tone,
                articles=d.articles,
            )
            for d in days
        ],
    )
