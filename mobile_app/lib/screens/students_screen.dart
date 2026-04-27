// lib/screens/students_screen.dart
// Lists all registered students with a "Train All" button.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../widgets/info_snackbar.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({super.key});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  List<Map<String, dynamic>> _students = [];
  bool _isLoading   = true;
  bool _isTraining  = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getStudents();
    setState(() {
      _isLoading = false;
      _students  = res['success'] == true
          ? List<Map<String, dynamic>>.from(res['students'] ?? [])
          : [];
    });
  }

  Future<void> _trainAll() async {
    setState(() => _isTraining = true);
    final res = await ApiService.trainAll();
    setState(() => _isTraining = false);

    if (!mounted) return;
    if (res['success'] == true) {
      final count = (res['results'] as List?)
              ?.where((r) => r['status'] == 'trained')
              .length ??
          0;
      InfoSnackbar.show(context, 'Trained $count student(s) successfully!');
    } else {
      InfoSnackbar.show(context, res['message'] ?? 'Training failed.',
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title      : const Text('Registered Students'),
        backgroundColor: const Color(0xFF161B22),
        actions    : [
          IconButton(
              onPressed: _load,
              icon     : const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          // ── Train-All banner ──
          Container(
            margin : const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color       : const Color(0xFF1A73E8).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border      : Border.all(
                  color: const Color(0xFF1A73E8).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.model_training,
                    color: Color(0xFF1A73E8), size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Re-train All Students',
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                      Text('Run after adding new students',
                          style: GoogleFonts.inter(
                              color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                _isTraining
                    ? const SizedBox(
                        width : 24,
                        height: 24,
                        child : CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF1A73E8)))
                    : ElevatedButton(
                        onPressed: _trainAll,
                        style: ElevatedButton.styleFrom(
                          minimumSize   : Size.zero,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                        ),
                        child: const Text('Train'),
                      ),
              ],
            ),
          ),

          // ── List ──
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF1A73E8)));
    }
    if (_students.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.group_off, color: Colors.white24, size: 56),
            const SizedBox(height: 12),
            Text('No students registered yet.',
                style:
                    GoogleFonts.inter(color: Colors.white38, fontSize: 15)),
            const SizedBox(height: 8),
            Text('Go to Register tab to add students.',
                style:
                    GoogleFonts.inter(color: Colors.white24, fontSize: 13)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding        : const EdgeInsets.symmetric(horizontal: 16),
      itemCount      : _students.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder    : (_, i) => _buildTile(_students[i], i),
    );
  }

  Widget _buildTile(Map<String, dynamic> s, int index) {
    final colors = [
      const Color(0xFF1A73E8),
      const Color(0xFF34A853),
      const Color(0xFFFBBC04),
      const Color(0xFFEA4335),
    ];
    final color = colors[index % colors.length];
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
            backgroundColor: color.withOpacity(0.15),
            child: Text(
              (s['name']?.toString().substring(0, 1) ?? '?').toUpperCase(),
              style: GoogleFonts.inter(
                  color: color, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s['name'] ?? '-',
                    style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                Text('SAP: ${s['sapid'] ?? '-'}',
                    style: GoogleFonts.inter(
                        color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          Text(
            s['created_at']?.toString().split(' ').first ?? '',
            style: GoogleFonts.inter(color: Colors.white24, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
