# app/schemas/office_schema.py

from pydantic import BaseModel, Field


class OfficeCreate(BaseModel):
    name: str = Field(..., min_length=3, max_length=100, strip_whitespace=True)
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    radius: int = Field(default=100, ge=10, le=5000)  # meter, min 10m max 5km


class OfficeUpdate(BaseModel):
    name: str | None = Field(None, min_length=3, max_length=100)
    latitude: float | None = Field(None, ge=-90, le=90)
    longitude: float | None = Field(None, ge=-180, le=180)
    radius: int | None = Field(None, ge=10, le=5000)


class OfficeResponse(BaseModel):
    id: str
    name: str
    latitude: float
    longitude: float
    radius: int

    class Config:
        from_attributes = True
