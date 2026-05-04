# Face Encoding model

import uuid
from sqlalchemy import Column, String, ForeignKey, JSON, TIMESTAMP, text
from app.db.database import Base

class FaceEncoding(Base):
    __tablename__ = "face_encodings"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"))

    # simpan encoding sebagai array (JSON)
    encoding = Column(JSON, nullable=False)

    created_at = Column(TIMESTAMP, server_default=text("CURRENT_TIMESTAMP"))
