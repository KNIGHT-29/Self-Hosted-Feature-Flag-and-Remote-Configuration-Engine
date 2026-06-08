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
def create_flag(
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

    return new_flag