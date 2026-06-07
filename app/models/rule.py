from sqlalchemy import Column, Integer, String, Float, DateTime, func
from app.database import Base


class Rule(Base):
    __tablename__ = "rules"

    id = Column(Integer, primary_key=True, index=True)

    feature_key = Column(
        String,
        nullable=False,
        index=True
    )

    rule_type = Column(
        String,
        nullable=False
    )

    rule_value = Column(
        String,
        nullable=True
    )

    rollout_percentage = Column(
        Float,
        default=100.0
    )

    created_at = Column(
        DateTime,
        server_default=func.now()
    )

    updated_at = Column(
        DateTime,
        server_default=func.now(),
        onupdate=func.now()
    )