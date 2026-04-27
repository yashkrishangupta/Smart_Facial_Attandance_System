"""
models/detector.py
YOLOv8 face detection.

Weight path priority:
  1. YOLO_WEIGHTS_PATH env var  (set by startup.py)
  2. models_weights/yolov8n-face.pt
  3. models_weights/yolov8n.pt
  4. Auto-download yolov8n.pt via ultralytics (last resort)
"""

import os
import cv2
import numpy as np
from ultralytics import YOLO

BASE_DIR     = os.path.dirname(os.path.abspath(__file__))
WEIGHTS_DIR  = os.path.normpath(os.path.join(BASE_DIR, '..', '..', 'models_weights'))

CONF_THRESHOLD = 0.40
MIN_FACE_SIZE  = 30

_yolo_model = None


def _get_model():
    global _yolo_model
    if _yolo_model is not None:
        return _yolo_model

    candidates = [
        os.environ.get("YOLO_WEIGHTS_PATH", ""),
        os.path.join(WEIGHTS_DIR, 'yolov8n-face.pt'),
        os.path.join(WEIGHTS_DIR, 'yolov8n.pt'),
        'yolov8n.pt',   # ultralytics auto-download last resort
    ]

    for path in candidates:
        if not path:
            continue
        if os.path.exists(path) or path == 'yolov8n.pt':
            print(f"[Detector] Loading YOLO model: {path}")
            _yolo_model = YOLO(path)
            print(f"[Detector] YOLO model ready.")
            return _yolo_model

    raise RuntimeError("No YOLO weights found. Run: python startup.py")


def detect_faces(image_bgr):
    model   = _get_model()
    results = model.predict(image_bgr, conf=CONF_THRESHOLD, verbose=False)
    faces   = []
    h, w    = image_bgr.shape[:2]
    for result in results:
        if result.boxes is None:
            continue
        for box in result.boxes:
            x1, y1, x2, y2 = map(int, box.xyxy[0])
            px = int((x2-x1)*0.10); py = int((y2-y1)*0.10)
            x1=max(0,x1-px); y1=max(0,y1-py)
            x2=min(w,x2+px); y2=min(h,y2+py)
            if (x2-x1)>=MIN_FACE_SIZE and (y2-y1)>=MIN_FACE_SIZE:
                faces.append(image_bgr[y1:y2, x1:x2])
    return faces


def detect_largest_face(image_bgr):
    model     = _get_model()
    results   = model.predict(image_bgr, conf=CONF_THRESHOLD, verbose=False)
    best_face = None
    best_area = 0
    h, w      = image_bgr.shape[:2]
    for result in results:
        if result.boxes is None:
            continue
        for box in result.boxes:
            x1, y1, x2, y2 = map(int, box.xyxy[0])
            area = (x2-x1)*(y2-y1)
            if area > best_area:
                best_area = area
                px=int((x2-x1)*0.10); py=int((y2-y1)*0.10)
                x1=max(0,x1-px); y1=max(0,y1-py)
                x2=min(w,x2+px); y2=min(h,y2+py)
                if (x2-x1)>=MIN_FACE_SIZE and (y2-y1)>=MIN_FACE_SIZE:
                    best_face = image_bgr[y1:y2, x1:x2]
    return best_face
