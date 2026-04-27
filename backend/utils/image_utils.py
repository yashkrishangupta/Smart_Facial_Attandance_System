"""
utils/image_utils.py
Utility helpers for reading images from HTTP requests.
"""

import cv2
import numpy as np
from flask import Request


def read_image_from_request(request: Request, field: str = 'image') -> np.ndarray:
    """
    Read an uploaded image from a multipart/form-data Flask request.

    Args:
        request: Flask request object.
        field:   Form field name that contains the image file.

    Returns:
        BGR numpy array.

    Raises:
        ValueError: if field is missing or image cannot be decoded.
    """
    if field not in request.files:
        raise ValueError(f"No '{field}' field found in the request.")

    file = request.files[field]
    if file.filename == '':
        raise ValueError("Empty filename submitted.")

    # Read raw bytes and decode via OpenCV (supports JPEG, PNG, etc.)
    file_bytes = np.frombuffer(file.read(), dtype=np.uint8)
    img = cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)

    if img is None:
        raise ValueError("Could not decode image. Ensure it is a valid JPEG/PNG.")

    return img


def read_image_from_path(path: str) -> np.ndarray:
    """Read an image file from disk into a BGR numpy array."""
    img = cv2.imread(path)
    if img is None:
        raise ValueError(f"Could not read image at: {path}")
    return img
