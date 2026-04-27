// lib/screens/attendance_screen.dart
// View attendance logs with date filtering and CSV/Excel download.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../services/api_service.dart';
import '../widgets/info_snackbar.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<Map<String, dynamic>> _records = [];
  bool   _isLoading      = true;
  bool   _isDownloading  = false;
  String? _selectedDate;

  @override
  void initState() {
    super.initState();
    // Default to today's records
    _selectedDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _loadAttendance();
  }

  Future<void> _loadAttendance() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getAttendance(date: _selectedDate);
    setState(() {
      _isLoading = false;
      if (res['success'] == true) {
        _records = List<Map<String, dynamic>>.from(res['records'] ?? []);
      } else {
        _records = [];
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context     : context,
      initialDate : _selectedDate != null
          ? DateTime.parse(_selectedDate!)
          : DateTime.now(),
      firstDate   : DateTime(2020),
      lastDate    : DateTime.now(),
      builder     : (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary  : Color(0xFF1A73E8),
            surface  : Color(0xFF161B22),
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _selectedDate = DateFormat('yyyy-MM-dd').format(picked));
    _loadAttendance();
  }

  void _clearFilter() {
    setState(() => _selectedDate = null);
    _loadAttendance();
  }

  Future<void> _download(String format) async {
    setState(() => _isDownloading = true);
    try {
      final url = ApiService.getDownloadUrl(
          format: format, date: _selectedDate);
      final dir      = await getApplicationDocumentsDirectory();
      final filename =
          'attendance_${_selectedDate ?? 'all'}_${DateTime.now().millisecondsSinceEpoch}.$format';
      final savePath = '${dir.path}/$filename';

      await Dio().download(url, savePath);
      if (!mounted) return;
      InfoSnackbar.show(context, 'Saved: $filename');
    } catch (e) {
      if (!mounted) return;
      InfoSnackbar.show(context, 'Download failed: $e', isError: true);
    } finally {
      setState(() => _isDownloading = false);
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title      : const Text('Attendance Log'),
        backgroundColor: const Color(0xFF161B22),
        actions    : [
          if (_isDownloading)
            const Padding(
              padding: EdgeInsets.all(14),
              child  : SizedBox(
                  width : 18,
                  height: 18,
                  child : CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white)),
            )
          else
            PopupMenuButton<String>(
              icon           : const Icon(Icons.download_outlined),
              onSelected     : _download,
              color          : const Color(0xFF161B22),
              itemBuilder    : (_) => [
                PopupMenuItem(
                    value: 'csv',
                    child: Text('Download CSV',
                        style: GoogleFonts.inter(color: Colors.white))),
                PopupMenuItem(
                    value: 'xlsx',
                    child: Text('Download Excel',
                        style: GoogleFonts.inter(color: Colors.white))),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color  : const Color(0xFF161B22),
      child  : Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color : const Color(0xFF0D1117),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined,
                        color: Color(0xFF1A73E8), size: 16),
                    const SizedBox(width: 8),
                    Text(
                      _selectedDate ?? 'All dates',
                      style: GoogleFonts.inter(
                          color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_selectedDate != null) ...[
            const SizedBox(width: 8),
            IconButton(
              onPressed: _clearFilter,
              icon: const Icon(Icons.close,
                  color: Colors.white38, size: 20),
              tooltip: 'Show all',
            ),
          ],
          const SizedBox(width: 4),
          IconButton(
            onPressed: _loadAttendance,
            icon: const Icon(Icons.refresh,
                color: Color(0xFF1A73E8)),
            tooltip: 'Refresh',
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF1A73E8)));
    }
    if (_records.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_busy,
                color: Colors.white24, size: 56),
            const SizedBox(height: 12),
            Text('No records found',
                style: GoogleFonts.inter(
                    color: Colors.white38, fontSize: 15)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding        : const EdgeInsets.all(16),
      itemCount      : _records.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder    : (_, i) => _buildRecordTile(_records[i]),
    );
  }

  Widget _buildRecordTile(Map<String, dynamic> rec) {
    final time = rec['timestamp']?.toString().split(' ').last ?? '';
    return Container(
      padding   : const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color        : const Color(0xFF161B22),
        borderRadius : BorderRadius.circular(12),
        border       : Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF1A73E8).withOpacity(0.15),
            child: Text(
              (rec['name']?.toString().substring(0, 1) ?? '?')
                  .toUpperCase(),
              style: GoogleFonts.inter(
                  color: const Color(0xFF1A73E8),
                  fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rec['name'] ?? '-',
                    style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text('SAP: ${rec['sapid'] ?? '-'}',
                    style: GoogleFonts.inter(
                        color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(rec['date'] ?? '',
                  style: GoogleFonts.inter(
                      color: Colors.white60, fontSize: 11)),
              Text(time.length > 5 ? time.substring(0, 5) : time,
                  style: GoogleFonts.inter(
                      color: const Color(0xFF34A853),
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
