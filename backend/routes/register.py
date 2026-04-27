"""
routes/register.py
POST /register

Registers a new student by:
1. Accepting sapid, name, and one or more face images.
2. Saving the raw images under dataset/raw/<sapid>/.
3. Inserting the student record into the database.

The student's embedding is generated later via POST /train.

Form fields:
    sapid  (str)  – unique student ID
    name   (str)  – student full name
    image  (file) – one or more images (repeat the field for multiple)
"""

import os
from flask import Blueprint, request, jsonify, current_app
from database.db import get_connection

register_bp = Blueprint('register', __name__)


@register_bp.route('/register', methods=['POST'])
def register_student():
    # ── 1. Validate form fields ───────────────────────────────────────────────
    sapid = request.form.get('sapid', '').strip()
    name  = request.form.get('name',  '').strip()

    if not sapid:
        return jsonify({'success': False, 'message': 'sapid is required'}), 400
    if not name:
        return jsonify({'success': False, 'message': 'name is required'}), 400

    images = request.files.getlist('image')   # supports multiple images
    if not images or images[0].filename == '':
        return jsonify({'success': False, 'message': 'At least one image is required'}), 400

    # ── 2. Save raw images ────────────────────────────────────────────────────
    raw_dir = os.path.join(current_app.config['UPLOAD_FOLDER'], 'raw', sapid)
    os.makedirs(raw_dir, exist_ok=True)

    saved_files = []
    for idx, img_file in enumerate(images):
        ext       = os.path.splitext(img_file.filename)[1] or '.jpg'
        filename  = f"{sapid}_{idx:03d}{ext}"
        save_path = os.path.join(raw_dir, filename)
        img_file.save(save_path)
        saved_files.append(filename)

    # ── 3. Upsert student in DB ───────────────────────────────────────────────
    conn   = get_connection()
    cursor = conn.cursor()
    try:
        cursor.execute(
            "INSERT OR REPLACE INTO students (sapid, name) VALUES (?, ?)",
            (sapid, name)
        )
        conn.commit()
    except Exception as e:
        conn.close()
        return jsonify({'success': False, 'message': str(e)}), 500
    finally:
        conn.close()

    return jsonify({
        'success'      : True,
        'message'      : f'Student "{name}" registered successfully.',
        'sapid'        : sapid,
        'images_saved' : saved_files,
        'note'         : 'Call POST /train to generate embeddings.'
    }), 201
