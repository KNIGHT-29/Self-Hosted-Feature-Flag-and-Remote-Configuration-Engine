from app.websocket.manager import manager
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.dependencies import get_db

from app.models.config import Config

from app.schemas.config import (
    ConfigCreate,
    ConfigUpdate,
    ConfigResponse
)

router = APIRouter(
    prefix="/configs",
    tags=["Configs"]
)


@router.post(
    "/",
    response_model=ConfigResponse
)
async def create_config(
    config: ConfigCreate,
    db: Session = Depends(get_db)
):

    existing = db.query(Config).filter(
        Config.key == config.key
    ).first()

    if existing:
        raise HTTPException(
            status_code=400,
            detail="Config already exists"
        )

    new_config = Config(
        key=config.key,
        value=config.value,
        value_type=config.value_type,
        description=config.description
    )

    db.add(new_config)
    db.commit()
    db.refresh(new_config)

    await manager.broadcast(
        {
            "type": "config_created",
            "key": new_config.key,
            "value": new_config.value,
            "value_type": new_config.value_type
        }
    )

    return new_config


@router.get(
    "/",
    response_model=list[ConfigResponse]
)
def get_configs(
    db: Session = Depends(get_db)
):
    return db.query(Config).all()


@router.get(
    "/{config_id}",
    response_model=ConfigResponse
)
def get_config(
    config_id: int,
    db: Session = Depends(get_db)
):

    config = db.query(Config).filter(
        Config.id == config_id
    ).first()

    if not config:
        raise HTTPException(
            status_code=404,
            detail="Config not found"
        )

    return config


@router.patch(
    "/{config_id}",
    response_model=ConfigResponse
)
async def update_config(
    config_id: int,
    update: ConfigUpdate,
    db: Session = Depends(get_db)
):

    config = db.query(Config).filter(
        Config.id == config_id
    ).first()

    if not config:
        raise HTTPException(
            status_code=404,
            detail="Config not found"
        )

    if update.value is not None:
        config.value = update.value

    if update.value_type is not None:
        config.value_type = update.value_type

    if update.description is not None:
        config.description = update.description

    db.commit()
    db.refresh(config)

    await manager.broadcast(
        {
            "type": "config_updated",
            "key": config.key,
            "value": config.value,
            "value_type": config.value_type
        }
    )

    return config


@router.delete("/{config_id}")
async def delete_config(
    config_id: int,
    db: Session = Depends(get_db)
):

    config = db.query(Config).filter(
        Config.id == config_id
    ).first()

    if not config:
        raise HTTPException(
            status_code=404,
            detail="Config not found"
        )

    config_key = config.key

    db.delete(config)
    db.commit()

    await manager.broadcast(
        {
            "type": "config_deleted",
            "key": config_key
        }
    )

    return {
        "message": "Config deleted"
    }