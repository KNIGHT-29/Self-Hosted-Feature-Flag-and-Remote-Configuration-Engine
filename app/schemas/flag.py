from pydantic import BaseModel


class FlagBase(BaseModel):
    key: str
    description: str | None = None
    enabled: bool = False


class FlagCreate(FlagBase):
    pass


class FlagUpdate(BaseModel):
    description: str | None = None
    enabled: bool | None = None


class FlagResponse(FlagBase):
    id: int

    class Config:
        from_attributes = True