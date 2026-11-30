import pytest
from fastapi.testclient import TestClient

from atlas.config import Settings
from atlas.db import build_engine
from atlas.main import create_app
from atlas.models import Base
from atlas.seed import seed_database


@pytest.fixture
def engine():
    database = build_engine("sqlite:///:memory:")
    Base.metadata.create_all(database)  # Test fixture only, never a runtime startup operation.
    seed_database(database)
    yield database
    database.dispose()


@pytest.fixture
def client(engine):
    app = create_app(Settings(environment="test", dev_auth=True, database_url="sqlite:///:memory:"), engine)
    with TestClient(app) as connection:
        yield connection

