from fastapi import FastAPI

from app.database import Base, engine

# Import models so SQLAlchemy can discover them
from app.models.flag import Flag
from app.models.config import Config
from app.models.rule import Rule
from app.models.client import Client

# Create all tables
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="Feature Flag Engine",
    version="1.0.0"
)


@app.get("/")
def root():
    return {
        "message": "Feature Flag Engine Running"
    }


@app.get("/health")
def health():
    return {
        "status": "healthy"
    }


@app.get("/version")
def version():
    return {
        "name": "Feature Flag Engine",
        "version": "1.0.0"
    }

from app.routers.flags import router as flag_router
app.include_router(flag_router)

app = FastAPI(
    title="Feature Flag Engine",
    version="1.0.0"
)

app.include_router(flag_router)