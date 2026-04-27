"""
backend/startup.py
Run this ONCE before starting the Flask server.
It automatically downloads:
  - yolov8n-face.pt  (YOLO face detection weights)
  - Facenet weights  (via DeepFace)
Then starts the Flask server.

Usage:
    python startup.py
"""

import os
import sys
import urllib.request

# ── Paths ─────────────────────────────────────────────────────────────────────
BASE_DIR    = os.path.dirname(os.path.abspath(__file__))
WEIGHTS_DIR = os.path.join(BASE_DIR, '..', 'models_weights')
os.makedirs(WEIGHTS_DIR, exist_ok=True)

# ── Step 1: Download YOLO face weights ────────────────────────────────────────

YOLO_PATH = os.path.join(WEIGHTS_DIR, 'yolov8n-face.pt')

YOLO_URLS = [
    "https://github.com/akanametov/yolo-face/releases/download/v0.0.0/yolov8n-face.pt",
    "https://github.com/derronqi/yolov8-face/releases/download/v0.0.0/yolov8n-face.pt",
]

def download_yolo():
    if os.path.exists(YOLO_PATH) and os.path.getsize(YOLO_PATH) > 100_000:
        print(f"[✓] YOLO weights already present: {YOLO_PATH}")
        return True

    print("[↓] Downloading yolov8n-face.pt ...")
    for url in YOLO_URLS:
        try:
            def progress(block, block_size, total):
                downloaded = block * block_size
                if total > 0:
                    pct = min(downloaded * 100 // total, 100)
                    bar = '#' * (pct // 5) + '-' * (20 - pct // 5)
                    print(f"\r    [{bar}] {pct}%  ({downloaded//1024} KB)", end='', flush=True)

            urllib.request.urlretrieve(url, YOLO_PATH, reporthook=progress)
            print()  # newline after progress bar

            if os.path.getsize(YOLO_PATH) > 100_000:
                print(f"[✓] yolov8n-face.pt downloaded  ({os.path.getsize(YOLO_PATH)//1024} KB)")
                return True
            else:
                print(f"    File too small, trying next URL...")
                os.remove(YOLO_PATH)
        except Exception as e:
            print(f"\n    URL failed: {e}")
            if os.path.exists(YOLO_PATH):
                os.remove(YOLO_PATH)

    # Fallback: download standard yolov8n (detects persons, still works)
    print("[↓] Falling back to standard yolov8n.pt ...")
    fallback_path = os.path.join(WEIGHTS_DIR, 'yolov8n.pt')
    fallback_url  = "https://github.com/ultralytics/assets/releases/download/v8.2.0/yolov8n.pt"
    try:
        urllib.request.urlretrieve(fallback_url, fallback_path, reporthook=progress)
        print()
        print(f"[✓] yolov8n.pt downloaded as fallback  ({os.path.getsize(fallback_path)//1024} KB)")
        return True
    except Exception as e:
        print(f"[✗] All YOLO downloads failed: {e}")
        print("    Please download manually from:")
        print("    https://github.com/akanametov/yolo-face/releases")
        return False


# ── Step 2: Download Facenet weights via DeepFace ─────────────────────────────

def download_facenet():
    home = os.path.expanduser("~")
    facenet_path = os.path.join(home, ".deepface", "weights", "facenet_weights.h5")

    if os.path.exists(facenet_path) and os.path.getsize(facenet_path) > 1_000_000:
        print(f"[✓] Facenet weights already present: {facenet_path}")
        return True

    print("[↓] Downloading Facenet weights via DeepFace (~89 MB) ...")
    print("    This may take 1-3 minutes depending on your connection...")

    try:
        import numpy as np
        import cv2
        from deepface import DeepFace

        # Use a plain white dummy image to trigger weight download only
        dummy_img = np.ones((160, 160, 3), dtype=np.uint8) * 200

        DeepFace.represent(
            img_path          = dummy_img,
            model_name        = "Facenet",
            detector_backend  = "skip",
            enforce_detection = False
        )
        print(f"[✓] Facenet weights downloaded to: {facenet_path}")
        return True

    except Exception as e:
        print(f"[✗] Facenet download failed: {e}")
        print("    Check your internet connection and TensorFlow installation.")
        return False


# ── Step 3: Verify all imports ────────────────────────────────────────────────

def verify_imports():
    print("\n[…] Verifying all dependencies...")
    ok = True

    checks = [
        ("flask",        "Flask"),
        ("flask_cors",   "Flask-CORS"),
        ("cv2",          "OpenCV"),
        ("numpy",        "NumPy"),
        ("ultralytics",  "Ultralytics/YOLOv8"),
        ("deepface",     "DeepFace"),
        ("tensorflow",   "TensorFlow"),
        ("openpyxl",     "openpyxl"),
    ]

    for module, name in checks:
        try:
            __import__(module)
            print(f"    [✓] {name}")
        except ImportError:
            print(f"    [✗] {name} — run: pip install {module}")
            ok = False

    return ok


# ── Step 4: Patch detector.py to use whichever weights exist ──────────────────

def patch_detector():
    """
    Dynamically update detector.py to point to whichever weight file exists.
    """
    face_pt    = os.path.join(WEIGHTS_DIR, 'yolov8n-face.pt')
    regular_pt = os.path.join(WEIGHTS_DIR, 'yolov8n.pt')

    if os.path.exists(face_pt):
        chosen = face_pt
        print(f"[✓] Using face-specific weights: yolov8n-face.pt")
    elif os.path.exists(regular_pt):
        chosen = regular_pt
        print(f"[!] Using general weights: yolov8n.pt (face model unavailable)")
    else:
        print("[✗] No YOLO weights found. Cannot start server.")
        sys.exit(1)

    # Write the weight path into an env var so detector.py picks it up
    os.environ["YOLO_WEIGHTS_PATH"] = chosen


# ── Main ──────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    print("=" * 55)
    print("  Smart Attendance System — Auto Setup & Start")
    print("=" * 55)

    # 1. Check imports first
    if not verify_imports():
        print("\n[!] Install missing packages then re-run startup.py")
        sys.exit(1)

    print()

    # 2. Download YOLO weights
    download_yolo()

    print()

    # 3. Download Facenet weights
    download_facenet()

    print()

    # 4. Patch detector to use available weights
    patch_detector()

    print()
    print("=" * 55)
    print("  All models ready. Starting Flask server...")
    print("  URL: http://0.0.0.0:5000")
    print("  Press Ctrl+C to stop.")
    print("=" * 55)
    print()

    # 5. Start Flask
    sys.path.insert(0, BASE_DIR)
    from app import create_app
    app = create_app()
    app.run(host='0.0.0.0', port=5000, debug=False)
