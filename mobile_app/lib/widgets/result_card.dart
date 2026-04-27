// lib/widgets/result_card.dart
// Displays the face recognition result after /recognize API call.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ResultCard extends StatelessWidget {
  final Map<String, dynamic> result;
  const ResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final bool recognized = result['recognized'] == true;
    final bool success    = result['success']    == true;
    final bool duplicate  = result['already_marked'] == true;

    if (!success && !recognized) {
      // Error or no-face case
      return _buildCard(
        color  : const Color(0xFFEA4335),
        icon   : Icons.face_retouching_off,
        title  : 'Not Recognized',
        subtitle: result['message'] ?? 'Face not found in database.',
      );
    }

    if (duplicate) {
      return _buildCard(
        color   : const Color(0xFFFBBC04),
        icon    : Icons.event_available,
        title   : result['name'] ?? 'Unknown',
        subtitle: '✓ Already marked today',
        sapid   : result['sapid'],
        score   : result['similarity'],
      );
    }

    return _buildCard(
      color   : const Color(0xFF34A853),
      icon    : Icons.how_to_reg,
      title   : result['name'] ?? 'Unknown',
      subtitle: '✓ Attendance Marked',
      sapid   : result['sapid'],
      score   : result['similarity'],
    );
  }

  Widget _buildCard({
    required Color   color,
    required IconData icon,
    required String  title,
    required String  subtitle,
    String?  sapid,
    double?  score,
  }) {
    return Container(
      padding   : const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color        : color.withOpacity(0.08),
        borderRadius : BorderRadius.circular(14),
        border       : Border.all(color: color.withOpacity(0.35), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding   : const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color : color.withOpacity(0.15),
              shape : BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.inter(
                        color     : Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize  : 16)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: GoogleFonts.inter(
                        color: color, fontSize: 12)),
                if (sapid != null)
                  Text('SAP: $sapid',
                      style: GoogleFonts.inter(
                          color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          if (score != null)
            Column(
              children: [
                Text('${(score * 100).toStringAsFixed(1)}%',
                    style: GoogleFonts.inter(
                        color     : color,
                        fontWeight: FontWeight.w700,
                        fontSize  : 18)),
                Text('match',
                    style: GoogleFonts.inter(
                        color: Colors.white38, fontSize: 10)),
              ],
            ),
        ],
      ),
    );
  }
}
