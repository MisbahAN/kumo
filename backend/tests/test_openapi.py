import json
from pathlib import Path

from kumo.api.app import create_app

SCHEMA = Path(__file__).parents[2] / "docs" / "openapi.json"


def current_schema() -> str:
    return json.dumps(create_app("", lambda: None).openapi(), indent=2) + "\n"


def test_committed_schema_is_current() -> None:
    # Regenerate with: uv run python -m tests.test_openapi
    assert SCHEMA.read_text() == current_schema()


if __name__ == "__main__":
    SCHEMA.write_text(current_schema())
