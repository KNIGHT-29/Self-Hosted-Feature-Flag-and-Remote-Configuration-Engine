from pydantic import BaseModel


class ConfigBase(BaseModel):
    key: str
    value: str
    value_type: str
    description: str | None = None


class ConfigCreate(ConfigBase):
    pass


class ConfigUpdate(BaseModel):
    value: str | None = None
    value_type: str | None = None
    description: str | None = None


class ConfigResponse(ConfigBase):
    id: int

    class Config:
        from_attributes = True