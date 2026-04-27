"""
routes/train.py
POST /train

Processes raw dataset images for all (or one) registered student(s):
1. Reads images from dataset/raw/<sapid>/
2. Detects faces with YOLOv8
3. Generates embeddings with Facenet/MobileFaceNet via DeepFace
4. Averages multiple embeddings and saves to dataset/processed/<sapid>/embedding.npy

Query param (optional):
    sapid – if provided, only trains that student; otherwise trains ALL.
"""

import os
from flask import Blueprint, request, jsonify, current_app
from database.db import get_connection
from models.detector import detect_faces
from models.recognizer import get_embedding, save_embedding
from utils.image_utils import read_image_from_path
import numpy as np

train_bp = Blueprint('train', __name__)


@train_bp.route('/train', methods=['POST'])
def train():
    target_sapid = request.form.get('sapid', '').strip() or None

    raw_base = os.path.join(current_app.config['UPLOAD_FOLDER'], 'raw')

    # Get the list of students to train
    conn   = get_connection()
    cursor = conn.cursor()
    if target_sapid:
        cursor.execute("SELECT sapid, name FROM students WHERE sapid = ?", (target_sapid,))
    else:
        cursor.execute("SELECT sapid, name FROM students")
    students = cursor.fetchall()
    conn.close()

    if not students:
        msg = f"No student found with sapid={target_sapid}" if target_sapid else "No students registered yet."
        return jsonify({'success': False, 'message': msg}), 404

    results = []

    for student in students:
        sapid = student['sapid']
        name  = student['name']
        raw_dir = os.path.join(raw_base, sapid)

        if not os.path.isdir(raw_dir):
            results.append({'sapid': sapid, 'status': 'skipped', 'reason': 'no images folder'})
            continue

        # Collect all image files
        image_files = [
            f for f in os.listdir(raw_dir)
            if f.lower().endswith(('.jpg', '.jpeg', '.png', '.bmp', '.webp'))
        ]

        if not image_files:
            results.append({'sapid': sapid, 'status': 'skipped', 'reason': 'no images found'})
            continue

        embeddings_list = []
        faces_found     = 0

        for img_file in image_files:
            img_path = os.path.join(raw_dir, img_file)
            try:
                # Step 1: Read image
                img_bgr = read_image_from_path(img_path)

                # Step 2: Detect face with YOLOv8
                faces = detect_faces(img_bgr)

                if not faces:
                    print(f"[Train] No face in {img_file}, skipping.")
                    continue

                # Use the largest face if multiple detected
                face = max(faces, key=lambda f: f.shape[0] * f.shape[1])
                faces_found += 1

                # Step 3: Generate embedding
                emb = get_embedding(face)
                embeddings_list.append(emb)

            except Exception as e:
                print(f"[Train] Error processing {img_file}: {e}")
                continue

        if not embeddings_list:
            results.append({'sapid': sapid, 'status': 'failed', 'reason': 'no valid faces detected'})
            continue

        # Step 4: Average all embeddings → more robust representation
        mean_embedding = np.mean(np.stack(embeddings_list), axis=0)

        # Step 5: Persist embedding
        save_embedding(sapid, mean_embedding)

        results.append({
            'sapid'        : sapid,
            'name'         : name,
            'status'       : 'trained',
            'images_used'  : faces_found,
            'total_images' : len(image_files)
        })
        print(f"[Train] ✓ {sapid} ({name}) trained with {faces_found} face(s).")

    return jsonify({
        'success': True,
        'results': results
    }), 200
