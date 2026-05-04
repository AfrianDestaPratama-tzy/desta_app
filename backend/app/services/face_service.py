# face_service.py

import face_recognition
import cv2
import numpy as np

def is_blurry(image):
    # deteksi blur (variance Laplacian)
    gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
    return cv2.Laplacian(gray, cv2.CV_64F).var() < 50  # threshold

def extract_face_encoding(image_path: str):
    image = face_recognition.load_image_file(image_path)

    # cek jumlah wajah
    locations = face_recognition.face_locations(image)
    if len(locations) == 0:
        return None, "Wajah tidak terdeteksi"
    if len(locations) > 1:
        return None, "Terdeteksi lebih dari 1 wajah"

    # cek blur
    image_cv = cv2.imread(image_path)
    if is_blurry(image_cv):
        return None, "Gambar blur, ulangi"

    encodings = face_recognition.face_encodings(image, locations)

    return encodings[0].tolist(), None