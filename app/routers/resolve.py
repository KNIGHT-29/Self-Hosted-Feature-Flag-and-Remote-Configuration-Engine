from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.dependencies import get_db

from app.models.client import Client
from app.models.flag import Flag

from app.services.resolver import resolve_feature

router = APIRouter(
    prefix="/resolve",
    tags=["Resolution"]
)


@router.get("/{feature_key}")
def resolve(
    feature_key: str,
    user_id: str,
    db: Session = Depends(get_db)
):
    client = db.query(Client).filter(
        Client.user_id == user_id
    ).first()

    if not client:
        raise HTTPException(
            status_code=404,
            detail="Client not found"
        )

    flag = db.query(Flag).filter(
        Flag.key == feature_key
    ).first()

    if not flag:
        raise HTTPException(
            status_code=404,
            detail="Feature not found"
        )

    enabled = resolve_feature(
        feature_key,
        client,
        db
    )

    return {
        "feature": feature_key,
        "user": user_id,
        "enabled": enabled
    }


@router.get("/")
def resolve_all(
    user_id: str,
    db: Session = Depends(get_db)
):
    client = db.query(Client).filter(
        Client.user_id == user_id
    ).first()

    if not client:
        raise HTTPException(
            status_code=404,
            detail="Client not found"
        )

    flags = db.query(Flag).all()

    results = {}

    for flag in flags:
        results[flag.key] = resolve_feature(
            flag.key,
            client,
            db
        )

    return {
        "user": user_id,
        "features": results
    }