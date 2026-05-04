# Validasi jarak lokasi

from math import radians, sin, cos, sqrt, atan2

def calculate_distance(lat1, lon1, lat2, lon2):
    R = 6371000  # meter

    dlat = radians(lat2 - lat1)
    dlon = radians(lon2 - lon1)

    a = sin(dlat/2)**2 + cos(radians(lat1)) * cos(radians(lat2)) * sin(dlon/2)**2
    c = 2 * atan2(sqrt(a), sqrt(1-a))

    return R * c

def is_within_radius(user_lat, user_lon, office_lat, office_lon, radius):
    distance = calculate_distance(user_lat, user_lon, office_lat, office_lon)
    return distance <= radius, distance