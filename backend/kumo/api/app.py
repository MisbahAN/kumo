import secrets
from collections.abc import AsyncIterator, Callable
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, Header, HTTPException

from kumo.api import backtest, candles, overlays, search, setups
from kumo.api import sentiment as sentiment_api
from kumo.data.cached_source import CachedSource
from kumo.data.news_sentiment import NewsSentiment
from kumo.data.symbol_search import SymbolMatch, search_symbols


def create_app(
    token: str,
    open_source: Callable[[], CachedSource],
    find_symbols: Callable[[str], list[SymbolMatch]] = search_symbols,
    sentiment: NewsSentiment | None = None,
) -> FastAPI:
    """`open_source` runs on the event loop thread: the cache's SQLite connection is
    single-threaded, so every handler is `async def` and shares that thread.
    shortcut: a slow fetch blocks other requests, move to a worker if the app needs overlap.
    """

    def check_token(x_kumo_token: str = Header("")) -> None:
        if not secrets.compare_digest(x_kumo_token, token):
            raise HTTPException(status_code=401, detail="bad token")

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        app.state.source = open_source()
        yield

    app = FastAPI(title="kumo", dependencies=[Depends(check_token)], lifespan=lifespan)

    app.include_router(candles.router)
    app.include_router(overlays.router)
    app.include_router(search.router)
    app.include_router(setups.router)
    app.include_router(backtest.router)
    app.state.search = find_symbols
    app.include_router(sentiment_api.router)
    app.state.sentiment = sentiment

    @app.get("/health")
    async def health() -> dict[str, str]:
        return {"status": "ok"}

    return app
