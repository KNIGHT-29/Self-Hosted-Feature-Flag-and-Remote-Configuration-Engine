from pydantic import BaseModel


class ClientBase(BaseModel):
    user_id: str
    user_type: str | None = None
    platform: str | None = None
    country: str | None = None


class ClientCreate(ClientBase):
    pass


class ClientResponse(ClientBase):
    id: int

    class Config:
        from_attributes = True