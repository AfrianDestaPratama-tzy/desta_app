# Office model

import uuid
from sqlalchemy import Column, String, Float, Integer
from app.db.database import Base

class Office(Base):
    __tablename__ = "offices"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String(100))

    latitude = Column(Float)
    longitude = Column(Float)

    radius = Column(Integer, default=100)  # meter