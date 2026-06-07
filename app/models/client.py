from sqlalchemy import Column, Integer, String, DateTime, func
from app.database import Base


class Client(Base):
    __tablename__ = "clients"

    id = Column(Integer, primary_key=True, index=True)

    user_id = Column(
        String,
        unique=True,
        nullable=False,
        index=True
    )

    user_type = Column(String)

    platform = Column(String)

    country = Column(String)

    created_at = Column(
        DateTime,
        server_default=func.now()
    )

    updated_at = Column(
        DateTime,
        server_default=func.now(),
        onupdate=func.now()
    )