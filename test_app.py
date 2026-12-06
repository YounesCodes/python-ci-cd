from fastapi.testclient import TestClient

from app import app

client = TestClient(app)


def test_index() -> None:
    res = client.get("/")
    assert res.status_code == 200
