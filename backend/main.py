"""
E-Commerce Demo API — FastAPI application entry point.

A demo REST API for customers, products, and orders backed by MySQL.
Designed for use with Microsoft Fabric mirroring demonstrations.
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text

from config import SessionLocal
from routes.customers import router as customers_router
from routes.products import router as products_router
from routes.orders import router as orders_router
from models import HealthResponse

app = FastAPI(
    title="E-Commerce Demo API",
    description=(
        "A demo REST API for customers, products, and orders backed by Azure MySQL. "
        "Built to showcase Microsoft Fabric mirroring capabilities."
    ),
    version="1.0.0",
)

# ---------------------------------------------------------------------------
# CORS Middleware
# ---------------------------------------------------------------------------
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:4200", "http://localhost:4201"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ---------------------------------------------------------------------------
# Include Routers
# ---------------------------------------------------------------------------
app.include_router(customers_router, prefix="/api")
app.include_router(products_router, prefix="/api")
app.include_router(orders_router, prefix="/api")


# ---------------------------------------------------------------------------
# Root & Health Endpoints
# ---------------------------------------------------------------------------


@app.get("/", tags=["Root"])
def root():
    """Welcome endpoint returning a simple greeting message."""
    return {
        "message": "Welcome to the E-Commerce Demo API",
        "docs": "/docs",
        "health": "/api/health",
    }


@app.get("/api/health", response_model=HealthResponse, tags=["Health"])
def health_check():
    """
    Health check endpoint that verifies the API is running
    and the database connection is functional.
    """
    db_status = "healthy"
    try:
        db = SessionLocal()
        db.execute(text("SELECT 1"))
        db.close()
    except Exception as exc:
        db_status = f"unhealthy: {exc}"

    return HealthResponse(
        status="healthy",
        database=db_status,
    )
