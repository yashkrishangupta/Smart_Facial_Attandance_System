"""
routes/recognize.py
POST /recognize

Full pipeline:
1. Receive image from mobile app
2. Detect face with YOLOv8
3. Generate embedding with Facenet/MobileFaceNet
4. Compare with stored embeddings (cosine similarity)
5. If match found → mark attendance (prevent duplicates same day)
6. Return JSON result to mobile app

Form fields:
    image (file) – JPEG/PNG from the mobile camera
"""

from flask import Blueprint, request, jsonify
from database.db import get_connection
from models.detector import detect_largest_face
from models.recognizer import get_embedding, load_all_embeddings, find_match
from utils.image_utils import read_image_from_request

recognize_bp = Blueprint('recognize', __name__)


@recognize_bp.route('/recognize', methods=['POST'])
def recognize():
    # ── 1. Read image from request ────────────────────────────────────────────
    try:
        img_bgr = read_image_from_request(request, field='image')
    except ValueError as e:
        return jsonify({'success': False, 'message': str(e)}), 400

    # ── 2. Detect the largest face with YOLOv8 ────────────────────────────────
    face = detect_largest_face(img_bgr)
    if face is None:
        return jsonify({
            'success'   : False,
            'message'   : 'No face detected in the image.',
            'recognized': False
        }), 200   # 200 so app can handle gracefully

    # ── 3. Generate embedding ─────────────────────────────────────────────────
    try:
        query_emb = get_embedding(face)
    except Exception as e:
        return jsonify({'success': False, 'message': f'Embedding error: {e}'}), 500

    # ── 4. Load stored embeddings and find best match ─────────────────────────
    stored = load_all_embeddings()
    if not stored:
        return jsonify({
            'success'   : False,
            'message'   : 'No trained students found. Run POST /train first.',
            'recognized': False
        }), 200

    sapid, similarity = find_match(query_emb, stored)

    if sapid is None:
        return jsonify({
            'success'    : False,
            'message'    : 'Face not recognized.',
            'recognized' : False,
            'similarity' : similarity
        }), 200

    # ── 5. Fetch student name ─────────────────────────────────────────────────
    conn   = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT name FROM students WHERE sapid = ?", (sapid,))
    row = cursor.fetchone()
    name = row['name'] if row else sapid

    # ── 6. Mark attendance (UNIQUE constraint prevents duplicates same day) ───
    try:
        cursor.execute(
            "INSERT INTO attendance (sapid, name) VALUES (?, ?)",
            (sapid, name)
        )
        conn.commit()
        already_marked = False
        attendance_msg = "Attendance marked successfully."
    except Exception:
        # UNIQUE(sapid, date) constraint violated → already marked today
        conn.rollback()
        already_marked = True
        attendance_msg = "Attendance already marked for today."
    finally:
        conn.close()

    return jsonify({
        'success'        : True,
        'recognized'     : True,
        'sapid'          : sapid,
        'name'           : name,
        'similarity'     : similarity,
        'already_marked' : already_marked,
        'message'        : attendance_msg
    }), 200
