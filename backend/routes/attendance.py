"""
routes/attendance.py

GET  /attendance            → JSON list of all attendance records
GET  /attendance?date=YYYY-MM-DD → filter by date
GET  /attendance/download?format=csv  → download CSV
GET  /attendance/download?format=xlsx → download Excel

"""

import io
import csv
import os
from flask import Blueprint, request, jsonify, Response, send_file
from database.db import get_connection

attendance_bp = Blueprint('attendance', __name__)


def _fetch_records(date_filter=None):
    """Query attendance records, optionally filtered by date."""
    conn   = get_connection()
    cursor = conn.cursor()
    if date_filter:
        cursor.execute(
            "SELECT sapid, name, timestamp, date FROM attendance WHERE date = ? ORDER BY timestamp DESC",
            (date_filter,)
        )
    else:
        cursor.execute(
            "SELECT sapid, name, timestamp, date FROM attendance ORDER BY timestamp DESC"
        )
    rows = cursor.fetchall()
    conn.close()
    return [dict(r) for r in rows]


# ── GET /attendance ───────────────────────────────────────────────────────────
@attendance_bp.route('/attendance', methods=['GET'])
def get_attendance():
    date_filter = request.args.get('date', '').strip() or None
    records     = _fetch_records(date_filter)
    return jsonify({
        'success': True,
        'count'  : len(records),
        'date'   : date_filter or 'all',
        'records': records
    }), 200


# ── GET /attendance/download ──────────────────────────────────────────────────
@attendance_bp.route('/attendance/download', methods=['GET'])
def download_attendance():
    fmt         = request.args.get('format', 'csv').lower()
    date_filter = request.args.get('date', '').strip() or None
    records     = _fetch_records(date_filter)

    if fmt == 'xlsx':
        return _download_xlsx(records, date_filter)
    else:
        return _download_csv(records, date_filter)


def _download_csv(records, date_filter):
    """Stream attendance as a CSV file."""
    output = io.StringIO()
    writer = csv.DictWriter(
        output,
        fieldnames=['sapid', 'name', 'date', 'timestamp'],
        lineterminator='\n'
    )
    writer.writeheader()
    writer.writerows(records)

    output.seek(0)
    filename = f"attendance_{date_filter or 'all'}.csv"

    return Response(
        output.getvalue(),
        mimetype='text/csv',
        headers={'Content-Disposition': f'attachment; filename="{filename}"'}
    )


def _download_xlsx(records, date_filter):
    """Stream attendance as an Excel .xlsx file (requires openpyxl)."""
    try:
        import openpyxl
    except ImportError:
        return jsonify({'success': False, 'message': 'openpyxl not installed. Run: pip install openpyxl'}), 500

    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Attendance"

    # Header row (bold)
    headers = ['SAPID', 'Name', 'Date', 'Timestamp']
    ws.append(headers)
    from openpyxl.styles import Font
    for cell in ws[1]:
        cell.font = Font(bold=True)

    # Data rows
    for rec in records:
        ws.append([rec['sapid'], rec['name'], rec['date'], rec['timestamp']])

    # Auto column widths
    for col in ws.columns:
        max_len = max(len(str(cell.value or '')) for cell in col)
        ws.column_dimensions[col[0].column_letter].width = max_len + 4

    # Write to in-memory buffer
    buffer = io.BytesIO()
    wb.save(buffer)
    buffer.seek(0)

    filename = f"attendance_{date_filter or 'all'}.xlsx"
    return send_file(
        buffer,
        mimetype='application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        as_attachment=True,
        download_name=filename
    )


# ── GET /students ─────────────────────────────────────────────────────────────
@attendance_bp.route('/students', methods=['GET'])
def get_students():
    """List all registered students."""
    conn   = get_connection()
    cursor = conn.cursor()
    cursor.execute("SELECT sapid, name, created_at FROM students ORDER BY name")
    rows = [dict(r) for r in cursor.fetchall()]
    conn.close()
    return jsonify({'success': True, 'count': len(rows), 'students': rows}), 200
