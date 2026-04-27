// lib/screens/register_screen.dart
// Register a new student: enter SAPID + Name, pick 3-5 photos, POST /register,
// then optionally trigger POST /train for that student.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../widgets/info_snackbar.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _sapidCtrl = TextEditingController();
  final _nameCtrl  = TextEditingController();
  final _picker    = ImagePicker();

  List<File> _selectedImages = [];
  bool _isLoading = false;
  String _status  = '';

  Future<void> _pickImages() async {
    final files = await _picker.pickMultiImage(imageQuality: 85);
    if (files.isEmpty) return;
    setState(() {
      _selectedImages = files.map((x) => File(x.path)).toList();
    });
  }

  Future<void> _takePhoto() async {
    final file = await _picker.pickImage(
        source: ImageSource.camera, imageQuality: 85);
    if (file == null) return;
    setState(() => _selectedImages.add(File(file.path)));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedImages.isEmpty) {
      InfoSnackbar.show(context, 'Please add at least one photo.', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _status    = 'Uploading student data…';
    });

    // Step 1 – Register
    final regResult = await ApiService.registerStudent(
      sapid : _sapidCtrl.text.trim(),
      name  : _nameCtrl.text.trim(),
      images: _selectedImages,
    );

    if (!(regResult['success'] as bool? ?? false)) {
      InfoSnackbar.show(
          context, regResult['message'] ?? 'Registration failed.',
          isError: true);
      setState(() => _isLoading = false);
      return;
    }

    setState(() => _status = 'Training face model… (may take ~30 s)');

    // Step 2 – Train just this student
    final trainResult = await ApiService.trainAll();

    setState(() => _isLoading = false);

    final trained = (trainResult['results'] as List?)?.any(
            (r) => r['sapid'] == _sapidCtrl.text.trim() &&
                r['status'] == 'trained') ??
        false;

    if (trained) {
      InfoSnackbar.show(
          context,
          '✓ ${_nameCtrl.text.trim()} registered & trained successfully!');
      _formKey.currentState!.reset();
      setState(() => _selectedImages = []);
    } else {
      InfoSnackbar.show(
          context,
          regResult['message'] ?? 'Registered, but training may have failed.',
          isError: true);
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: const Text('Register Student'),
        backgroundColor: const Color(0xFF161B22),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── SAPID ──
              _label('Student SAP ID'),
              const SizedBox(height: 6),
              _textField(
                controller: _sapidCtrl,
                hint     : 'e.g. 500123456',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'SAP ID is required' : null,
              ),
              const SizedBox(height: 16),

              // ── Name ──
              _label('Full Name'),
              const SizedBox(height: 6),
              _textField(
                controller: _nameCtrl,
                hint     : 'e.g. Rahul Sharma',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Name is required' : null,
              ),
              const SizedBox(height: 24),

              // ── Photo section ──
              _label('Face Photos  (3-5 recommended)'),
              const SizedBox(height: 10),
              _buildImageGrid(),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickImages,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _takePhoto,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Camera'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Submit ──
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _submit,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.person_add),
                label: Text(_isLoading ? _status : 'Register & Train'),
              ),

              if (_isLoading) ...[
                const SizedBox(height: 12),
                Text(_status,
                    style: GoogleFonts.inter(
                        color: Colors.white54, fontSize: 13),
                    textAlign: TextAlign.center),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: GoogleFonts.inter(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w500),
      );

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: GoogleFonts.inter(color: Colors.white),
      decoration: InputDecoration(
        hintText    : hint,
        hintStyle   : const TextStyle(color: Colors.white30),
        filled      : true,
        fillColor   : const Color(0xFF161B22),
        border      : OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide  : const BorderSide(color: Colors.white12)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide  : const BorderSide(color: Colors.white12)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide  : const BorderSide(color: Color(0xFF1A73E8))),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }

  Widget _buildImageGrid() {
    if (_selectedImages.isEmpty) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color : const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Center(
          child: Text('No photos selected',
              style: GoogleFonts.inter(color: Colors.white30)),
        ),
      );
    }
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount       : _selectedImages.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder     : (context, i) => Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(_selectedImages[i],
                  width: 90, height: 90, fit: BoxFit.cover),
            ),
            Positioned(
              top  : 2,
              right: 2,
              child: GestureDetector(
                onTap: () =>
                    setState(() => _selectedImages.removeAt(i)),
                child: Container(
                  decoration: const BoxDecoration(
                      color: Colors.black54, shape: BoxShape.circle),
                  child: const Icon(Icons.close,
                      color: Colors.white, size: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sapidCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }
}
