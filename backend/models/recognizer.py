"""
models/recognizer.py
Face embedding generation using DeepFace (MobileFaceNet backend).

DeepFace wraps MobileFaceNet (and other models) cleanly.
All embeddings are stored as .npy files under:
    dataset/processed/<sapid>/embedding.npy

Public interface:
    get_embedding(face_bgr)         -> 1-D numpy array (512-d)
    load_all_embeddings()           -> dict {sapid: embedding}
    save_embedding(sapid, embedding)
    find_match(query_embedding, stored_embeddings, threshold)
                                    -> (sapid, similarity) or (None, 0.0)
"""

import os
import pickle
import numpy as np
from deepface import DeepFace

# ── Paths ────────────────────────────────────────────────────────────────────
DATASET_DIR = os.path.join(os.path.dirname(__file__), '..', '..', 'dataset', 'processed')
os.makedirs(DATASET_DIR, exist_ok=True)

EMBEDDINGS_CACHE = os.path.join(
    os.path.dirname(__file__), '..', '..', 'models_weights', 'embeddings.pkl'
)

# ── Model config ─────────────────────────────────────────────────────────────
MODEL_NAME   = "Facenet"        # DeepFace model; Facenet ≈ MobileFaceNet family
DETECTOR     = "skip"           # We already cropped the face with YOLO
FACE_SIZE    = (160, 160)       # Facenet input size

# ── Cosine similarity threshold ───────────────────────────────────────────────
# Below this value the faces are considered NOT the same person.
SIMILARITY_THRESHOLD = 0.60


# ── Core functions ────────────────────────────────────────────────────────────

def get_embedding(face_bgr: np.ndarray) -> np.ndarray:
    """
    Generate a 512-d (or 128-d) face embedding from a cropped BGR face image.

    Args:
        face_bgr: Cropped face image (numpy array, BGR).

    Returns:
        1-D numpy array (the embedding vector).

    Raises:
        ValueError: if DeepFace cannot process the image.
    """
    import cv2

    # Resize to Facenet input size
    face_resized = cv2.resize(face_bgr, FACE_SIZE)

    # DeepFace expects RGB
    face_rgb = cv2.cvtColor(face_resized, cv2.COLOR_BGR2RGB)

    result = DeepFace.represent(
        img_path   = face_rgb,
        model_name = MODEL_NAME,
        detector_backend = DETECTOR,   # skip because face already cropped
        enforce_detection = False
    )
    # DeepFace returns a list of dicts; pick the first embedding
    embedding = np.array(result[0]['embedding'])
    return embedding


def cosine_similarity(a: np.ndarray, b: np.ndarray) -> float:
    """Return cosine similarity ∈ [-1, 1] between two vectors."""
    norm_a = np.linalg.norm(a)
    norm_b = np.linalg.norm(b)
    if norm_a == 0 or norm_b == 0:
        return 0.0
    return float(np.dot(a, b) / (norm_a * norm_b))


def save_embedding(sapid: str, embedding: np.ndarray) -> None:
    """Persist an embedding vector to disk as a .npy file."""
    student_dir = os.path.join(DATASET_DIR, sapid)
    os.makedirs(student_dir, exist_ok=True)
    npy_path = os.path.join(student_dir, 'embedding.npy')
    np.save(npy_path, embedding)
    print(f"[Recognizer] Saved embedding for {sapid} → {npy_path}")


def load_all_embeddings() -> dict:
    """
    Load all stored embeddings from disk.

    Returns:
        dict mapping sapid (str) → embedding (numpy array).
    """
    embeddings = {}
    if not os.path.isdir(DATASET_DIR):
        return embeddings
    for sapid in os.listdir(DATASET_DIR):
        npy_path = os.path.join(DATASET_DIR, sapid, 'embedding.npy')
        if os.path.isfile(npy_path):
            embeddings[sapid] = np.load(npy_path)
    return embeddings


def find_match(
    query_embedding: np.ndarray,
    stored_embeddings: dict,
    threshold: float = SIMILARITY_THRESHOLD
):
    """
    Compare query embedding against all stored embeddings.

    Args:
        query_embedding:  embedding of the unknown face.
        stored_embeddings: dict { sapid: embedding }.
        threshold: minimum cosine similarity to accept a match.

    Returns:
        (sapid, similarity)  if match found.
        (None, 0.0)          if no match above threshold.
    """
    best_sapid  = None
    best_score  = -1.0

    for sapid, stored_emb in stored_embeddings.items():
        score = cosine_similarity(query_embedding, stored_emb)
        if score > best_score:
            best_score = score
            best_sapid = sapid

    if best_score >= threshold:
        return best_sapid, round(best_score, 4)
    return None, round(best_score, 4)
