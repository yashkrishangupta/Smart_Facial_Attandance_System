// lib/widgets/info_snackbar.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class InfoSnackbar {
  static void show(BuildContext context, String message,
      {bool isError = false}) {
    final color =
        isError ? const Color(0xFFEA4335) : const Color(0xFF34A853);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: GoogleFonts.inter(color: Colors.white, fontSize: 13)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
