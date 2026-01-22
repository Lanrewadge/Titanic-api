import pytest
from unittest.mock import patch, MagicMock


class TestAppFactory:
    """Tests for application factory."""

    def test_create_app_returns_flask_app(self):
        """Test that create_app returns a Flask application."""
        with patch("src.app.db") as mock_db:
            mock_db.init_app = MagicMock()
            from src.app import create_app

            app = create_app("development")

            assert app is not None
            assert app.name == "src.app"

    def test_index_route_exists(self):
        """Test that index route is registered."""
        with patch("src.app.db") as mock_db:
            mock_db.init_app = MagicMock()
            from src.app import create_app

            app = create_app("development")

            with app.test_client() as client:
                response = client.get("/")
                assert response.status_code == 200
                assert b"Titanic API" in response.data


class TestConfig:
    """Tests for configuration module."""

    def test_development_config(self):
        """Test development configuration."""
        from src.config import Development

        assert Development.DEBUG is True
        assert Development.TESTING is False

    def test_production_config(self):
        """Test production configuration."""
        from src.config import Production

        assert Production.DEBUG is False
        assert Production.TESTING is False

    def test_app_config_mapping(self):
        """Test app_config dictionary mapping."""
        from src.config import app_config

        assert "development" in app_config
        assert "production" in app_config
