import logging
import os

from flask import Flask, jsonify
from sqlalchemy import text
from prometheus_flask_exporter import PrometheusMetrics
from pythonjsonlogger import jsonlogger

from .config import app_config
from .models import db
from .views.people import people_api as people


def setup_logging(app: Flask) -> None:
    """Configure structured JSON logging."""
    log_handler = logging.StreamHandler()
    formatter = jsonlogger.JsonFormatter(
        fmt="%(asctime)s %(levelname)s %(name)s %(message)s",
        datefmt="%Y-%m-%dT%H:%M:%S",
    )
    log_handler.setFormatter(formatter)

    app.logger.handlers = []
    app.logger.addHandler(log_handler)
    app.logger.setLevel(logging.INFO)

    logging.getLogger("werkzeug").handlers = []
    logging.getLogger("werkzeug").addHandler(log_handler)


def setup_metrics(app: Flask) -> PrometheusMetrics:
    """Configure Prometheus metrics."""
    metrics = PrometheusMetrics(app)
    metrics.info("app_info", "Titanic API", version="1.0.0")
    return metrics


def setup_tracing(app: Flask) -> None:
    """Configure OpenTelemetry tracing."""
    if os.getenv("OTEL_EXPORTER_OTLP_ENDPOINT"):
        from opentelemetry import trace
        from opentelemetry.instrumentation.flask import FlaskInstrumentor
        from opentelemetry.sdk.trace import TracerProvider
        from opentelemetry.sdk.trace.export import BatchSpanProcessor
        from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import (
            OTLPSpanExporter,
        )
        from opentelemetry.sdk.resources import Resource

        resource = Resource.create({"service.name": "titanic-api"})
        provider = TracerProvider(resource=resource)
        processor = BatchSpanProcessor(OTLPSpanExporter())
        provider.add_span_processor(processor)
        trace.set_tracer_provider(provider)

        FlaskInstrumentor().instrument_app(app)
        app.logger.info("OpenTelemetry tracing enabled")


def create_app(env_name: str) -> Flask:
    """
    Initializes the application registers

    Parameters:
        env_name: the name of the environment to initialize the app with

    Returns:
        The initialized app instance
    """
    app = Flask(__name__)
    app.config.from_object(app_config[env_name])

    # Setup observability
    setup_logging(app)
    setup_metrics(app)
    setup_tracing(app)

    db.init_app(app)
    app.register_blueprint(people, url_prefix="/")

    @app.route("/", methods=["GET"])
    def index():
        """Root endpoint."""
        return jsonify({"message": "Welcome to the Titanic API", "status": "healthy"})

    @app.route("/health", methods=["GET"])
    def health():
        """Health check endpoint for Kubernetes probes."""
        return jsonify({"status": "healthy"})

    @app.route("/ready", methods=["GET"])
    def ready():
        """Readiness check endpoint."""
        try:
            db.session.execute(text("SELECT 1"))
            return jsonify({"status": "ready", "database": "connected"})
        except Exception as e:
            app.logger.error(f"Readiness check failed: {e}")
            return jsonify({"status": "not ready", "database": "disconnected"}), 503

    return app
