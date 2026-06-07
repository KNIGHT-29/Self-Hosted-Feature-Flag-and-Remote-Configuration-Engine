from sqlalchemy import Column, Integer, String, DateTime, func
from app.database import Base


class Config(Base):
    __tablename__ = "configs"

    id = Column(Integer, primary_key=True, index=True)

    key = Column(String, unique=True, nullable=False, index=True)

    value = Column(String, nullable=False)

    value_type = Column(String, nullable=False)

    description = Column(String)

    created_at = Column(DateTime, server_default=func.now())

    updated_at = Column(
        DateTime,
        server_default=func.now(),
        onupdate=func.now()
    )