from pydantic import BaseModel


class Asset(BaseModel):
    id: int
    hostname: str
    tipo: str
    estado: str
