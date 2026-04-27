"""
database/db.py
Initializes the SQLite database and defines the schema.

Tables:
  - students   : stores sapid, name, embedding path
  - attendance : stores sapid, timestamp, date (unique per day)
"""

import sqlite3
import os

DB_PATH = os.path.join(os.path.dirname(__file__), '..', 'attendance.db')


def get_connection():
    """Return a connection to the SQLite database."""
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row   # rows behave like dicts
    return conn


def init_db():
    """Create tables if they don't already exist."""
    conn = get_connection()
    cursor = conn.cursor()

    # --- Students table ---
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS students (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            sapid       TEXT    UNIQUE NOT NULL,
            name        TEXT    NOT NULL,
            created_at  TEXT    DEFAULT (datetime('now','localtime'))
        )
    """)

    # --- Attendance table ---
    # UNIQUE(sapid, date) prevents duplicate attendance on the same day
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS attendance (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            sapid       TEXT    NOT NULL,
            name        TEXT    NOT NULL,
            timestamp   TEXT    DEFAULT (datetime('now','localtime')),
            date        TEXT    DEFAULT (date('now','localtime')),
            UNIQUE(sapid, date),
            FOREIGN KEY(sapid) REFERENCES students(sapid)
        )
    """)

    conn.commit()
    conn.close()
    print("[DB] Database initialized successfully.")
