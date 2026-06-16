"""
Database configuration and session management for the E-Commerce Demo API.
Loads settings from .env file and configures SQLAlchemy engine/session.
"""

import os
from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, declarative_base

# Load environment variables from .env file
load_dotenv()


class Settings:
    """Application settings loaded from environment variables."""

    DB_HOST: str = os.getenv("DB_HOST", "localhost")
    DB_PORT: int = int(os.getenv("DB_PORT", "3306"))
    DB_USER: str = os.getenv("DB_USER", "root")
    DB_PASSWORD: str = os.getenv("DB_PASSWORD", "")
    DB_NAME: str = os.getenv("DB_NAME", "ecommerce_demo")
    DB_SSL_REQUIRED: bool = os.getenv("DB_SSL_REQUIRED", "false").lower() == "true"

    @property
    def database_url(self) -> str:
        """Build the SQLAlchemy database URL."""
        return (
            f"mysql+pymysql://{self.DB_USER}:{self.DB_PASSWORD}"
            f"@{self.DB_HOST}:{self.DB_PORT}/{self.DB_NAME}"
        )


settings = Settings()

# Build connect_args based on SSL configuration
connect_args: dict = {}
if settings.DB_SSL_REQUIRED:
    connect_args["ssl"] = {
        "ssl_verify_cert": True,
        "ssl_verify_identity": True,
    }

# Create SQLAlchemy engine
engine = create_engine(
    settings.database_url,
    pool_pre_ping=True,
    connect_args=connect_args,
)

# Create session factory
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

# Declarative base for ORM models
Base = declarative_base()


def get_db():
    """
    FastAPI dependency that provides a database session.
    Yields a session and ensures it is closed after the request completes.
    """
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
