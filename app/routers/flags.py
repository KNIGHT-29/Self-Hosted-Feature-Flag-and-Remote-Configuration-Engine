from app.websocket.manager import manager
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.dependencies import get_db
from app.models.flag import Flag

from app.schemas.flag import (
    FlagCreate,
    FlagUpdate,
    FlagResponse
)

router = APIRouter(
    prefix="/flags",
    tags=["Flags"]
)


@router.post(
    "/",
    response_model=FlagResponse
)
async def create_flag(
    flag: FlagCreate,
    db: Session = Depends(get_db)
):

    existing = db.query(Flag).filter(
        Flag.key == flag.key
    ).first()

    if existing:
        raise HTTPException(
            status_code=400,
            detail="Flag already exists"
        )

    new_flag = Flag(
        key=flag.key,
        description=flag.description,
        enabled=flag.enabled
    )

    db.add(new_flag)
    db.commit()
    db.refresh(new_flag)

    await manager.broadcast(
        {
            "type": "flag_created",
            "key": new_flag.key,
            "enabled": new_flag.enabled
        }
    )

    return new_flag


@router.get(
    "/",
    response_model=list[FlagResponse]
)
def get_flags(
    db: Session = Depends(get_db)
):
    return db.query(Flag).all()


@router.get(
    "/{flag_id}",
    response_model=FlagResponse
)
def get_flag(
    flag_id: int,
    db: Session = Depends(get_db)
):

    flag = db.query(Flag).filter(
        Flag.id == flag_id
    ).first()

    if not flag:
        raise HTTPException(
            status_code=404,
            detail="Flag not found"
        )

    return flag


@router.patch(
    "/{flag_id}",
    response_model=FlagResponse
)
async def update_flag(
    flag_id: int,
    update: FlagUpdate,
    db: Session = Depends(get_db)
):

    flag = db.query(Flag).filter(
        Flag.id == flag_id
    ).first()

    if not flag:
        raise HTTPException(
            status_code=404,
            detail="Flag not found"
        )

    if update.description is not None:
        flag.description = update.description

    if update.enabled is not None:
        flag.enabled = update.enabled

    db.commit()
    db.refresh(flag)

    await manager.broadcast(
        {
            "type": "flag_updated",
            "key": flag.key,
            "enabled": flag.enabled
        }
    )

    return flag


@router.delete("/{flag_id}")
async def delete_flag(
    flag_id: int,
    db: Session = Depends(get_db)
):

    flag = db.query(Flag).filter(
        Flag.id == flag_id
    ).first()

    if not flag:
        raise HTTPException(
            status_code=404,
            detail="Flag not found"
        )

    flag_key = flag.key

    db.delete(flag)
    db.commit()

    await manager.broadcast(
        {
            "type": "flag_deleted",
            "key": flag_key
        }
    )

    return {
        "message": "Flag deleted"
    }