from fastapi.testclient import TestClient

from kumo.api.app import create_app


def make_client() -> TestClient:
    return TestClient(create_app("secret", lambda: None))


def test_health_needs_the_token() -> None:
    with make_client() as client:
        assert client.get("/health").status_code == 401
        assert client.get("/health", headers={"X-Kumo-Token": "wrong"}).status_code == 401
        ok = client.get("/health", headers={"X-Kumo-Token": "secret"})
        assert ok.json() == {"status": "ok"}
