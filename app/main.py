from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.database import Base, engine

from app.models.flag import Flag
from app.models.config import Config
from app.models.rule import Rule
from app.models.client import Client

from app.routers.flags import router as flag_router
from app.routers.configs import router as config_router
from app.routers.rules import router as rule_router
from app.routers.clients import router as client_router
from app.routers.resolve import router as resolve_router
from app.routers.websocket import router as websocket_router

Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="Feature Flag Engine",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(flag_router)
app.include_router(config_router)
app.include_router(rule_router)
app.include_router(client_router)
app.include_router(resolve_router)
app.include_router(websocket_router)


@app.get("/")
def root():
    return {"message": "Feature Flag Engine Running"}


@app.get("/health")
def health():
    return {"status": "healthy"}


@app.get("/version")
def version():
    return {
        "name": "Feature Flag Engine",
        "version": "1.0.0",
    }