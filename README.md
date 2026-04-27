# 📱 Smart Facial Attendance System

> Mobile-based automated attendance system using **YOLOv8 face detection** and **MobileFaceNet (Facenet)** recognition, with a **Flutter Android app** and **Python Flask** backend.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Setup Guide](#setup-guide)
- [API Reference](#api-reference)
- [Flutter App](#flutter-app)
- [How It Works](#how-it-works)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)

---

## Overview

A student scans their face using the mobile app → the backend detects the face with YOLOv8 → generates a 512-d embedding with Facenet → matches against stored embeddings using cosine similarity → marks attendance in SQLite with duplicate prevention.

---

## Features

- ✅ **YOLOv8** real-time face detection
- ✅ **Facenet / MobileFaceNet** face recognition (512-d embeddings)
- ✅ **Cosine similarity** matching with configurable threshold
- ✅ **Duplicate prevention** — one attendance per student per day (SQL UNIQUE constraint)
- ✅ **Flutter Android app** — camera scan, gallery picker, front/back camera switch
- ✅ **REST API** — register, train, recognize, attendance logs
- ✅ **CSV & Excel export** with date filtering
- ✅ **Auto model download** — YOLO and Facenet weights downloaded on first run
- ✅ **Ngrok support** — works over mobile data, no same-WiFi requirement

---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter 3.x (Dart) |
| Backend API | Python 3.10 / Flask 3.0 |
| Face Detection | YOLOv8n-face (Ultralytics) |
| Face Recognition | DeepFace / Facenet (MobileFaceNet family) |
| Database | SQLite 3 |
| HTTP Client (Flutter) | http package |
| Excel Export | openpyxl |
| Tunnel (optional) | Ngrok |

---

## Project Structure

```
smart_attendance/
│
├── backend/                          # Python Flask API
│   ├── app.py                        # Flask app factory — registers all blueprints
│   ├── startup.py                    # ← RUN THIS — auto-downloads models + starts server
│   ├── requirements.txt              # Python dependencies
│   ├── attendance.db                 # SQLite database (auto-created on first run)
│   │
│   ├── database/
│   │   ├── __init__.py
│   │   └── db.py                     # Schema definition + get_connection() helper
│   │
│   ├── models/
│   │   ├── __init__.py
│   │   ├── detector.py               # YOLOv8 face detection — detect_largest_face()
│   │   └── recognizer.py             # Facenet embeddings — get_embedding(), find_match()
│   │
│   ├── routes/
│   │   ├── __init__.py
│   │   ├── register.py               # POST /register
│   │   ├── train.py                  # POST /train
│   │   ├── recognize.py              # POST /recognize
│   │   └── attendance.py             # GET /attendance, GET /attendance/download, GET /students
│   │
│   └── utils/
│       ├── __init__.py
│       └── image_utils.py            # Read image from Flask request → BGR numpy array
│
├── mobile_app/                       # Flutter Android App
│   ├── pubspec.yaml                  # Flutter dependencies
│   ├── android/
│   │   └── app/src/main/
│   │       └── AndroidManifest.xml   # Camera + internet permissions
│   │
│   └── lib/
│       ├── main.dart                 # App entry point + dark theme setup
│       │
│       ├── screens/
│       │   ├── home_screen.dart      # Bottom navigation (4 tabs)
│       │   ├── scan_screen.dart      # Camera preview + face scan + result card
│       │   ├── register_screen.dart  # Student registration form + photo picker
│       │   ├── attendance_screen.dart# Attendance log with date filter + download
│       │   └── students_screen.dart  # Registered students list + Train All button
│       │
│       ├── services/
│       │   └── api_service.dart      # All HTTP calls to Flask backend
│       │
│       └── widgets/
│           ├── result_card.dart      # Recognition result display card
│           └── info_snackbar.dart    # Success/error snackbar helper
│
├── dataset/
│   ├── raw/                          # Uploaded face images: raw/<sapid>/photo_000.jpg
│   └── processed/                    # Generated embeddings: processed/<sapid>/embedding.npy
│
└── models_weights/
    └── yolov8n-face.pt               # Auto-downloaded by startup.py
```

---

## Setup Guide

### Prerequisites

| Tool | Version | Download |
|---|---|---|
| Python | 3.9 – 3.11 | https://python.org |
| Flutter | 3.x | https://flutter.dev |
| Android Studio | Any recent | https://developer.android.com/studio |
| Git | Any | https://git-scm.com |

---

### Backend Setup

```bash
# 1. Navigate to backend
cd smart_attendance/backend

# 2. Create virtual environment
python -m venv venv

# 3. Activate
# Windows:
venv\Scripts\activate
# macOS/Linux:
source venv/bin/activate

# 4. Install dependencies
pip install -r requirements.txt

# 5. Start server (auto-downloads models on first run)
python startup.py
```

**First run downloads:**
- `yolov8n-face.pt` — ~6 MB (YOLO face detection weights)
- `facenet_weights.h5` — ~89 MB (Facenet recognition weights)

Server starts at: `http://0.0.0.0:5000`

---

### Flutter App Setup

```bash
# 1. Navigate to mobile app
cd smart_attendance/mobile_app

# 2. Regenerate Android files (first time only)
flutter create --project-name smart_attendance --org com.smartattendance .

# 3. Create asset folders
mkdir -p assets/animations assets/images

# 4. Set your backend URL
# Open lib/services/api_service.dart and set:
# static const String baseUrl = 'http://YOUR_IP:5000';

# 5. Install packages
flutter pub get

# 6. Build release APK
flutter build apk --release --split-per-abi
```

APK location:
```
build/app/outputs/flutter-apk/app-arm64-v8a-release.apk  ← install this on phone
```

---

### Network Configuration

| Scenario | baseUrl to set |
|---|---|
| Android Emulator | `http://10.0.2.2:5000` |
| Phone on same WiFi as PC | `http://192.168.x.x:5000` (your PC IP from `ipconfig`) |
| Phone on mobile data (Ngrok) | `https://xxxx.ngrok-free.app` |

**Using Ngrok (recommended for real phone):**
```bash
# Terminal 1 — start backend
python startup.py

# Terminal 2 — start ngrok tunnel
ngrok http 5000
# Copy the https://xxxx.ngrok-free.app URL → paste in api_service.dart → rebuild APK
```

---

## API Reference

### POST /register
Register a new student with face photos.

```bash
curl -X POST http://localhost:5000/register \
  -F "sapid=590014798" \
  -F "name=Yash Krishan Gupta" \
  -F "image=@photo1.jpg" \
  -F "image=@photo2.jpg"
```

**Response:**
```json
{
  "success": true,
  "message": "Student registered successfully.",
  "sapid": "590014798",
  "images_saved": ["590014798_000.jpg", "590014798_001.jpg"],
  "note": "Call POST /train to generate embeddings."
}
```

---

### POST /train
Generate face embeddings from registered photos.

```bash
# Train all students
curl -X POST http://localhost:5000/train

# Train specific student
curl -X POST http://localhost:5000/train -F "sapid=590014798"
```

---

### POST /recognize
Detect and identify face, mark attendance.

```bash
curl -X POST http://localhost:5000/recognize \
  -F "image=@test_photo.jpg"
```

**Response (recognized):**
```json
{
  "success": true,
  "recognized": true,
  "sapid": "590014798",
  "name": "Yash Krishan Gupta",
  "similarity": 0.8721,
  "already_marked": false,
  "message": "Attendance marked successfully."
}
```

---

### GET /attendance
Fetch attendance records.

```bash
# All records
curl http://localhost:5000/attendance

# Filter by date
curl "http://localhost:5000/attendance?date=2025-04-18"
```

---

### GET /attendance/download
Download attendance as file.

```bash
# CSV
curl "http://localhost:5000/attendance/download?format=csv" -o attendance.csv

# Excel
curl "http://localhost:5000/attendance/download?format=xlsx" -o attendance.xlsx
```

---

### GET /students
List all registered students.

```bash
curl http://localhost:5000/students
```

---

## Flutter App

### Screens

| Screen | Description |
|---|---|
| **Scan** | Back camera (default) with oval guide. Switch button for front/back. Gallery picker. Shows result card with name, SAP ID, similarity %, status. |
| **Register** | SAP ID + Name form. Multi-photo picker (camera or gallery). Register & Train in one tap. |
| **Attendance** | Date-filtered records. Download CSV or Excel. Refresh button. |
| **Students** | All registered students. Re-train All button. |

### Key Features
- 🔄 **Camera switch** — toggle front/back camera mid-session
- 🖼️ **Gallery picker** — use existing photos instead of live camera
- 💾 **Persistent result** — last scan result saved across tab switches
- 🟢 **Connection badge** — real-time online/offline indicator with retry button

---

## How It Works

```
┌─────────────────┐     JPEG image      ┌──────────────────────┐
│  Flutter App    │ ──── POST /recognize ──▶  Flask Backend      │
│  (Android)      │                     │                      │
│                 │ ◀── JSON response ────  1. YOLOv8 detect    │
│  Shows:         │                     │  2. Crop face        │
│  • Name         │                     │  3. Facenet embed    │
│  • SAP ID       │                     │  4. Cosine match     │
│  • Similarity % │                     │  5. Mark attendance  │
│  • Status       │                     └──────────┬───────────┘
└─────────────────┘                                │
                                                   ▼
                                          ┌─────────────────┐
                                          │  SQLite DB      │
                                          │  students       │
                                          │  attendance     │
                                          │  UNIQUE(sapid,  │
                                          │  date)          │
                                          └─────────────────┘
```

---

## Configuration

### Recognition Threshold

In `backend/models/recognizer.py`:
```python
SIMILARITY_THRESHOLD = 0.60  # default
```

| Value | Effect |
|---|---|
| 0.50 | More lenient — fewer false negatives |
| 0.60 | Recommended (balanced) |
| 0.70 | Stricter — fewer false positives |

### YOLO Confidence

In `backend/models/detector.py`:
```python
CONF_THRESHOLD = 0.40  # default
```

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `No face detected` | Use good lighting; face clearly visible and centered |
| `Face not recognized` | Register more photos (5+ recommended, different angles) |
| `Connection refused` in app | Make sure `python startup.py` is running |
| `Wrong IP` | Run `ipconfig` (Windows) or `ifconfig` (Mac/Linux) to find current IP |
| APK build fails (OneDrive) | Move project to `C:\smart_attendance` outside OneDrive |
| `numpy` / `opencv` conflict | Run `pip install "numpy<2.0"` then `pip install opencv-python-headless` |
| `tf-keras` missing | Run `pip install tf-keras` |
| Camera permission denied | Phone Settings → Apps → Smart Attendance → Permissions → Camera → Allow |
| Emulator connection refused | Use `http://10.0.2.2:5000` not `localhost` for emulator |

---

## Daily Usage

```bash
# On laptop — start backend every time
cd smart_attendance/backend
venv\Scripts\activate
python startup.py

# On phone — just open the Smart Attendance app
# Backend must be running and reachable
```

---

## Author

**Yash Krishan Gupta**
SAP ID: 590014798 | Batch 1 (Data Science)
University of Petroleum & Energy Studies (UPES), Dehradun

Under guidance of **Dr. Mritunjay Kumar**
