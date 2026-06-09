from app.websocket.manager import manager
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.dependencies import get_db
from app.models.rule import Rule

from app.schemas.rule import (
    RuleCreate,
    RuleUpdate,
    RuleResponse
)

router = APIRouter(
    prefix="/rules",
    tags=["Rules"]
)


@router.post("/", response_model=RuleResponse)
async def create_rule(
    rule: RuleCreate,
    db: Session = Depends(get_db)
):
    new_rule = Rule(
        feature_key=rule.feature_key,
        rule_type=rule.rule_type,
        rule_value=rule.rule_value,
        rollout_percentage=rule.rollout_percentage
    )

    db.add(new_rule)
    db.commit()
    db.refresh(new_rule)

    await manager.broadcast(
        {
            "type": "rule_created",
            "feature_key": new_rule.feature_key,
            "rule_type": new_rule.rule_type
        }
    )

    return new_rule


@router.get("/", response_model=list[RuleResponse])
def get_rules(
    db: Session = Depends(get_db)
):
    return db.query(Rule).all()


@router.get("/{rule_id}", response_model=RuleResponse)
def get_rule(
    rule_id: int,
    db: Session = Depends(get_db)
):
    rule = db.query(Rule).filter(
        Rule.id == rule_id
    ).first()

    if not rule:
        raise HTTPException(
            status_code=404,
            detail="Rule not found"
        )

    return rule


@router.patch("/{rule_id}", response_model=RuleResponse)
async def update_rule(
    rule_id: int,
    update: RuleUpdate,
    db: Session = Depends(get_db)
):
    rule = db.query(Rule).filter(
        Rule.id == rule_id
    ).first()

    if not rule:
        raise HTTPException(
            status_code=404,
            detail="Rule not found"
        )

    if update.rule_type is not None:
        rule.rule_type = update.rule_type

    if update.rule_value is not None:
        rule.rule_value = update.rule_value

    if update.rollout_percentage is not None:
        rule.rollout_percentage = update.rollout_percentage

    db.commit()
    db.refresh(rule)

    await manager.broadcast(
        {
            "type": "rule_updated",
            "feature_key": rule.feature_key,
            "rule_type": rule.rule_type
        }
    )

    return rule


@router.delete("/{rule_id}")
async def delete_rule(
    rule_id: int,
    db: Session = Depends(get_db)
):
    rule = db.query(Rule).filter(
        Rule.id == rule_id
    ).first()

    if not rule:
        raise HTTPException(
            status_code=404,
            detail="Rule not found"
        )

    feature_key = rule.feature_key
    rule_type = rule.rule_type

    db.delete(rule)
    db.commit()

    await manager.broadcast(
        {
            "type": "rule_deleted",
            "feature_key": feature_key,
            "rule_type": rule_type
        }
    )

    return {
        "message": "Rule deleted"
    }