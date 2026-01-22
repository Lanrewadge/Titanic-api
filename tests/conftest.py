import pytest
from unittest.mock import patch, MagicMock


@pytest.fixture
def app():
    """Create application for testing."""
    with patch("src.app.db") as mock_db:
        mock_db.init_app = MagicMock()
        from src.app import create_app

        app = create_app("development")
        app.config["TESTING"] = True
        yield app


@pytest.fixture
def client(app):
    """Create test client."""
    return app.test_client()
