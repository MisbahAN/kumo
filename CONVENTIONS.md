# Conventions

## Code
- Ponytail (full): smallest complete change, nothing speculative.
- Pick libraries and design as we go, simplest first.
- Should read hand-written: clean, minimal, no AI slop.
- Python: PEP 8 via ruff, type hints everywhere.
- Records: NamedTuple or frozen slots dataclass. Interfaces: Protocol.
- Clear boring names; i, n, pos only in tiny scopes.
- Maps named key_to_value, e.g. symbol_to_candles.
- Comments only explain why. Docstrings only on public API.

## Git and PRs
- Commits and PR titles: 3–8 words, Conventional Commits.
- Plain commits: no trailers (even co-author), no AI attribution.
- PR body: What / Why / Check / Skipped-risks, phone-readable.
- Small PRs. Merge only after CI passes.
- Repos stay private.

## Money
- Everything free. Ask before any paid service, plan or CI minutes.

## Communication
- Concise, plain words, short sentences. No walls of text.
- One-line why for each key decision.
- Ask before assuming; offer a recommended default.
- Name chats/threads 2–5 words, area first.
- Daily summary of progress.
- End with what was skipped and any risk.
- Never write to other connected apps without asking first.
