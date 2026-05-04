# Compare wajah dengan multi encoding + threshold

import face_recognition
import numpy as np

THRESHOLD = 0.5  # 🔥 lebih kecil = lebih ketat (0.4–0.6 ideal)

def compare_face(known_encodings: list, unknown_encoding: list):
    """
    known_encodings: List[List[float]]
    unknown_encoding: List[float]
    """

    if len(known_encodings) == 0:
        return False, None

    known_np = np.array(known_encodings)
    unknown_np = np.array(unknown_encoding)

    # hitung distance ke semua encoding
    distances = np.linalg.norm(known_np - unknown_np, axis=1)

    min_distance = np.min(distances)

    # cocok kalau dibawah threshold
    is_match = min_distance < THRESHOLD

    return is_match, float(min_distance)