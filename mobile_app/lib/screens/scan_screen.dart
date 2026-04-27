// lib/screens/scan_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../widgets/result_card.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraReady   = false;
  bool _isProcessing    = false;
  bool _isCheckingConn  = false;
  bool _isConnected     = false;
  bool _isFrontCamera   = false;   // default: back camera
  Map<String, dynamic>? _result;
  String _connStatus    = 'Checking...';
  final ImagePicker _picker = ImagePicker();

  // ── Saved last result key ─────────────────────────────────────────────────
  static const String _lastResultKey = 'last_scan_result';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLastResult();   // load previous result immediately
    _checkConnection();
  }

  // ── Load last scan result from local storage ──────────────────────────────
  Future<void> _loadLastResult() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_lastResultKey);
    if (saved != null) {
      setState(() => _result = jsonDecode(saved) as Map<String, dynamic>);
    }
  }

  // ── Save scan result to local storage ─────────────────────────────────────
  Future<void> _saveLastResult(Map<String, dynamic> result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastResultKey, jsonEncode(result));
  }

  // ── Check backend connection ───────────────────────────────────────────────
  Future<void> _checkConnection() async {
    setState(() { _isCheckingConn = true; _connStatus = 'Connecting...'; });
    final result = await ApiService.checkHealth();
    setState(() {
      _isConnected    = result['success'] == true;
      _connStatus     = _isConnected ? 'Connected' : (result['message'] ?? 'Failed');
      _isCheckingConn = false;
    });
    if (_isConnected) _initCamera();
  }

  // ── Init camera (back camera by default) ──────────────────────────────────
  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      await _startCamera(_isFrontCamera);
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  Future<void> _startCamera(bool useFront) async {
    // Dispose previous controller
    await _controller?.dispose();
    setState(() => _isCameraReady = false);

    final direction = useFront
        ? CameraLensDirection.front
        : CameraLensDirection.back;

    final cam = _cameras.firstWhere(
      (c) => c.lensDirection == direction,
      orElse: () => _cameras.first,
    );

    _controller = CameraController(
      cam,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await _controller!.initialize();
    if (mounted) setState(() => _isCameraReady = true);
  }

  // ── Switch between front and back camera ─────────────────────────────────
  Future<void> _switchCamera() async {
    _isFrontCamera = !_isFrontCamera;
    await _startCamera(_isFrontCamera);
  }

  // ── Capture from camera ───────────────────────────────────────────────────
  Future<void> _captureAndRecognize() async {
    if (!_isCameraReady || _isProcessing) return;
    setState(() { _isProcessing = true; _result = null; });
    try {
      final xFile = await _controller!.takePicture();
      await _sendImage(File(xFile.path));
    } catch (e) {
      setState(() => _result = {'success': false, 'message': 'Capture error: $e'});
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // ── Pick from gallery ─────────────────────────────────────────────────────
  Future<void> _pickFromGallery() async {
    if (_isProcessing) return;
    final picked = await _picker.pickImage(
      source      : ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() { _isProcessing = true; _result = null; });
    try {
      await _sendImage(File(picked.path));
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // ── Send image to backend /recognize ─────────────────────────────────────
  Future<void> _sendImage(File imageFile) async {
    final response = await ApiService.recognizeFace(imageFile);
    setState(() => _result = response);
    // Save result so it persists after tab switch
    await _saveLastResult(response);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (!_isConnected) _buildOfflineBanner(),
            Expanded(child: _buildCameraArea()),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: ResultCard(result: _result!),
              ),
            _buildBottomControls(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      color: const Color(0xFF161B22),
      child: Row(
        children: [
          const Icon(Icons.face_retouching_natural,
              color: Color(0xFF1A73E8), size: 24),
          const SizedBox(width: 10),
          Text('Face Scan',
              style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          const Spacer(),
          // Connection status badge
          GestureDetector(
            onTap: _checkConnection,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _isConnected
                    ? const Color(0xFF34A853).withOpacity(0.15)
                    : const Color(0xFFEA4335).withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _isConnected
                      ? const Color(0xFF34A853).withOpacity(0.5)
                      : const Color(0xFFEA4335).withOpacity(0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isCheckingConn
                        ? Icons.sync
                        : _isConnected
                            ? Icons.wifi
                            : Icons.wifi_off,
                    size: 12,
                    color: _isConnected
                        ? const Color(0xFF34A853)
                        : const Color(0xFFEA4335),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isCheckingConn
                        ? 'Checking...'
                        : _isConnected
                            ? 'Online'
                            : 'Offline',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _isConnected
                          ? const Color(0xFF34A853)
                          : const Color(0xFFEA4335),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: const Color(0xFFEA4335).withOpacity(0.1),
      child: Column(
        children: [
          Text(_connStatus,
              style: GoogleFonts.inter(
                  color: const Color(0xFFEA4335), fontSize: 12),
              textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            'Start backend: python startup.py\nCheck IP in api_service.dart',
            style:
                GoogleFonts.inter(color: Colors.white38, fontSize: 11),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _checkConnection,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEA4335).withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: const Color(0xFFEA4335).withOpacity(0.5)),
              ),
              child: Text('Retry',
                  style: GoogleFonts.inter(
                      color: const Color(0xFFEA4335),
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraArea() {
    if (!_isConnected) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: Colors.white24, size: 64),
            const SizedBox(height: 12),
            Text('Backend offline',
                style: GoogleFonts.inter(
                    color: Colors.white38, fontSize: 14)),
          ],
        ),
      );
    }
    if (!_isCameraReady) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1A73E8)),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview
        CameraPreview(_controller!),

        // Face oval guide
        Center(
          child: Container(
            width: 230,
            height: 280,
            decoration: BoxDecoration(
              border: Border.all(
                  color: const Color(0xFF1A73E8).withOpacity(0.8),
                  width: 2.5),
              borderRadius: BorderRadius.circular(115),
            ),
          ),
        ),

        // Camera switch button (top right of preview)
        Positioned(
          top: 12,
          right: 12,
          child: GestureDetector(
            onTap: _switchCamera,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24),
              ),
              child: Icon(
                _isFrontCamera
                    ? Icons.camera_rear
                    : Icons.camera_front,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),

        // Camera label
        Positioned(
          top: 12,
          left: 12,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _isFrontCamera ? 'Front Camera' : 'Back Camera',
              style: GoogleFonts.inter(
                  color: Colors.white70, fontSize: 11),
            ),
          ),
        ),

        // Processing overlay
        if (_isProcessing)
          Container(
            color: Colors.black54,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                      color: Color(0xFF1A73E8)),
                  const SizedBox(height: 16),
                  Text('Recognizing face...',
                      style:
                          GoogleFonts.inter(color: Colors.white)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          // Gallery button
          Expanded(
            flex: 1,
            child: OutlinedButton.icon(
              onPressed:
                  (_isProcessing || !_isConnected) ? null : _pickFromGallery,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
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

          // Capture button
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: (!_isConnected || _isProcessing || !_isCameraReady)
                  ? null
                  : _captureAndRecognize,
              icon: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.camera_alt),
              label: Text(_isProcessing
                  ? 'Processing...'
                  : !_isConnected
                      ? 'Offline'
                      : 'Capture'),
            ),
          ),

          const SizedBox(width: 12),

          // Clear result button
          Expanded(
            flex: 1,
            child: OutlinedButton.icon(
              onPressed: _result == null
                  ? null
                  : () async {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.remove(_lastResultKey);
                      setState(() => _result = null);
                    },
              icon: const Icon(Icons.clear, size: 18),
              label: const Text('Clear'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white38,
                side: const BorderSide(color: Colors.white12),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}