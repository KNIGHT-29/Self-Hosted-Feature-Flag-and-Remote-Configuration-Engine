from sqlalchemy import Column, Integer, String, Boolean, DateTime, func
from app.database import Base


class Flag(Base):
    __tablename__ = "flags"

    id = Column(Integer, primary_key=True, index=True)

    key = Column(String, unique=True, nullable=False, index=True)

    description = Column(String)

    enabled = Column(Boolean, default=False)

    created_at = Column(DateTime, server_default=func.now())

    updated_at = Column(
        DateTime,
        server_default=func.now(),
        onupdate=func.now()
    )