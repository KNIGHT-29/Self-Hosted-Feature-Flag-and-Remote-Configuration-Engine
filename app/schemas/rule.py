from pydantic import BaseModel


class RuleBase(BaseModel):
    feature_key: str
    rule_type: str
    rule_value: str | None = None
    rollout_percentage: float = 100.0


class RuleCreate(RuleBase):
    pass


class RuleUpdate(BaseModel):
    rule_type: str | None = None
    rule_value: str | None = None
    rollout_percentage: float | None = None


class RuleResponse(RuleBase):
    id: int

    class Config:
        from_attributes = True