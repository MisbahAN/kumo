from fastapi import APIRouter, HTTPException, Query, Request
from pydantic import BaseModel

router = APIRouter()


class MatchOut(BaseModel):
    symbol: str
    name: str
    exchange: str
    kind: str


# A plain `def` runs on a worker thread: search never touches the SQLite cache.
@router.get("/search")
def get_search(request: Request, query: str = Query(min_length=1)) -> list[MatchOut]:
    try:
        matches = request.app.state.search(query)
    except Exception as error:
        raise HTTPException(status_code=502, detail="Yahoo search failed") from error
    return [MatchOut(**match._asdict()) for match in matches]
