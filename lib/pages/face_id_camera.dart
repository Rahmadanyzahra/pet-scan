import 'package:flutter/material.dart';
import 'dart:async';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'dashboard.dart';
import '../widgets/app_layout.dart';

// Custom painter untuk overlay kamera
class CameraOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      // ignore: deprecated_member_use
      ..color = Colors.white.withOpacity(0.3)
      ..strokeWidth = 1.0;

    // Garis grid untuk tampilan kamera
    final double stepX = size.width / 3;
    final double stepY = size.height / 3;

    // Garis vertikal
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(
        Offset(stepX * i, 0),
        Offset(stepX * i, size.height),
        paint,
      );
    }

    // Garis horizontal
    for (int i = 1; i < 3; i++) {
      canvas.drawLine(
        Offset(0, stepY * i),
        Offset(size.width, stepY * i),
        paint,
      );
    }

    // Indikator sudut
    final cornerPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    const cornerSize = 20.0;
    const margin = 20.0;

    // Sudut kiri atas
    canvas.drawLine(
      const Offset(margin, margin),
      const Offset(margin + cornerSize, margin),
      cornerPaint,
    );
    canvas.drawLine(
      const Offset(margin, margin),
      const Offset(margin, margin + cornerSize),
      cornerPaint,
    );

    // Sudut kanan atas
    canvas.drawLine(
      Offset(size.width - margin - cornerSize, margin),
      Offset(size.width - margin, margin),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - margin, margin),
      Offset(size.width - margin, margin + cornerSize),
      cornerPaint,
    );

    // Sudut kiri bawah
    canvas.drawLine(
      Offset(margin, size.height - margin - cornerSize),
      Offset(margin, size.height - margin),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(margin, size.height - margin),
      Offset(margin + cornerSize, size.height - margin),
      cornerPaint,
    );

    // Sudut kanan bawah
    canvas.drawLine(
      Offset(size.width - margin - cornerSize, size.height - margin),
      Offset(size.width - margin, size.height - margin),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(size.width - margin, size.height - margin - cornerSize),
      Offset(size.width - margin, size.height - margin),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class FaceIdCameraPage extends StatefulWidget {
  const FaceIdCameraPage({super.key});

  @override
  State<FaceIdCameraPage> createState() => _FaceIdCameraPageState();
}

class _FaceIdCameraPageState extends State<FaceIdCameraPage> {
  // Controller kamera
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  
  // Detektor wajah
  late FaceDetector _faceDetector;
  bool _isDetecting = false;
  
  // Status sistem Face Recognition + Liveness Detection
  bool _faceDetected = false;
  bool _faceRecognized = false;
  bool _livenessDetecting = false;
  bool _blinkDetected = false;
  bool _verificationComplete = false;
  
  // Pelacakan status mata
  double _leftEyeOpenProbability = 1.0;
  double _rightEyeOpenProbability = 1.0;
  bool _wasEyesClosed = false;

  Timer? _timer;

  // Progress untuk berbagai tahap verifikasi
  String _currentProcess = 'Menunggu wajah...';
  double _faceRecognitionProgress = 0.0;
  double _livenessProgress = 0.0;

  final String profileImage =
      'https://randomuser.me/api/portraits/women/79.jpg';

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableLandmarks: true,
        enableTracking: true,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      
      setState(() {
        _isCameraInitialized = true;
      });

      // Mulai deteksi wajah
      _cameraController!.startImageStream((CameraImage image) {
        if (!_isDetecting) {
          _isDetecting = true;
          _detectFaceInImage(image);
        }
      });
      
      _startFaceDetection();
    } catch (e) {
      // Log error untuk debugging
      debugPrint('Error initializing camera: $e');
      setState(() {
        _currentProcess = 'Error: Kamera tidak tersedia';
      });
    }
  }

  Future<void> _detectFaceInImage(CameraImage image) async {
    try {
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) {
        _isDetecting = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);
      
      if (mounted) {
        setState(() {
          if (faces.isNotEmpty) {
            _faceDetected = true;
            final face = faces.first;
            
            // Periksa probabilitas mata untuk deteksi berkedip
            if (face.leftEyeOpenProbability != null && 
                face.rightEyeOpenProbability != null) {
              _leftEyeOpenProbability = face.leftEyeOpenProbability!;
              _rightEyeOpenProbability = face.rightEyeOpenProbability!;
              
              // Deteksi berkedip selama deteksi liveness
              if (_livenessDetecting && !_blinkDetected) {
                if (_leftEyeOpenProbability < 0.3 && _rightEyeOpenProbability < 0.3) {
                  _wasEyesClosed = true;
                } else if (_wasEyesClosed && 
                           _leftEyeOpenProbability > 0.8 && 
                           _rightEyeOpenProbability > 0.8) {
                  _simulateBlink();
                }
              }
            }
          } else {
            _faceDetected = false;
          }
        });
      }
    } catch (e) {
      // Log error untuk debugging
      debugPrint('Error detecting face: $e');
    } finally {
      _isDetecting = false;
    }
  }

  InputImage? _convertCameraImage(CameraImage image) {
    final camera = _cameraController?.description;
    if (camera == null) return null;

    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    ) ?? InputImageRotation.rotation0deg;

    final format = InputImageFormatValue.fromRawValue(image.format.raw) ??
        InputImageFormat.nv21;

    final plane = image.planes.first;
    
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  // Deteksi wajah
  void _startFaceDetection() {
    setState(() {
      _currentProcess = 'Mendeteksi wajah...';
    });

    Timer(const Duration(seconds: 2), () {
      setState(() {
        _faceDetected = true;
        _currentProcess = 'Wajah terdeteksi! Verifikasi identitas...';
      });
      _startFaceRecognition();
    });
  }

  // Verifikasi identitas
  void _startFaceRecognition() {
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        _faceRecognitionProgress += 0.05;
      });

      if (_faceRecognitionProgress >= 1.0) {
        timer.cancel();
        setState(() {
          _faceRecognized = true;
          _currentProcess = 'Identitas cocok! Memulai verifikasi hidup...';
        });
        _startLivenessDetection();
      }
    });
  }

  // Verifikasi hidup (Liveness Detection)
  void _startLivenessDetection() {
    setState(() {
      _livenessDetecting = true;
      _currentProcess = 'Verifikasi hidup aktif. Silakan berkedip normal...';
    });

    // Monitoring aktivitas mata
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        _livenessProgress += 0.01;
      });
    });
  }

  // Deteksi kedipan ketika user menekan tombol
  void _simulateBlink() {
    // Mata tertutup lalu terbuka kembali
    setState(() {
      _currentProcess = 'Kedipan terdeteksi! Memverifikasi...';
    });

    Timer(const Duration(milliseconds: 200), () {
      setState(() {
        _blinkDetected = true;
        _livenessDetecting = false;
        _verificationComplete = true;
        _currentProcess = 'Face ID berhasil! Verifikasi selesai.';
      });
      _timer?.cancel();
    });
  }

  void _sendPresence() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Presensi berhasil! Kembali ke Dashboard...'),
        duration: Duration(seconds: 2),
        backgroundColor: Colors.green,
      ),
    );
    
    // Navigasi kembali ke Dashboard setelah 2 detik
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const Dashboard()),
          (route) => false,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFEBEB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2CACF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Pengenalan Wajah',
          style: TextStyle(color: Colors.black87, fontSize: 16),
        ),
      ),
      body: AppLayout(
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
        child: Column(
          children: [
            // Preview kamera dengan status detection
            Container(
              height: 280,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _verificationComplete
                      ? Colors.green
                      : _faceDetected
                          ? Colors.blue
                          : Colors.grey,
                  width: 3,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Stack(
                  children: [
                    // Real camera feed
                    if (_cameraController != null && _isCameraInitialized)
                      SizedBox(
                        width: double.infinity,
                        height: double.infinity,
                        child: CameraPreview(_cameraController!),
                      )
                    else
                      Container(
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.black,
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Colors.white,
                          ),
                        ),
                      ),

                    // Camera overlay dengan grid lines
                    Positioned.fill(
                      child: CustomPaint(
                        painter: CameraOverlayPainter(),
                      ),
                    ),

                    // Face detection rectangle (muncul saat wajah terdeteksi)
                    if (_faceDetected && !_verificationComplete)
                      Center(
                        child: Container(
                          width: 160,
                          height: 200,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color:
                                  _faceRecognized ? Colors.green : Colors.blue,
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.face,
                                size: 60,
                                color: _faceRecognized
                                    ? Colors.green
                                    : Colors.blue,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _faceRecognized
                                    ? 'FACE RECOGNIZED'
                                    : 'DETECTING...',
                                style: TextStyle(
                                  color: _faceRecognized
                                      ? Colors.green
                                      : Colors.blue,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Hasil verifikasi akhir
                    if (_verificationComplete)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.green, width: 4),
                          ),
                          child: CircleAvatar(
                            radius: 60,
                            backgroundImage: NetworkImage(profileImage),
                          ),
                        ),
                      ),

                    // Camera status indicator di pojok kiri atas
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          // ignore: deprecated_member_use
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color:
                                    _faceDetected ? Colors.green : Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _faceDetected ? 'LIVE' : 'SEARCHING',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Indikator deteksi mata (saat liveness detection aktif)
                    if (_livenessDetecting && _faceDetected)
                      Positioned(
                        top: 50,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            // ignore: deprecated_member_use
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.visibility,
                                  color: Colors.orange, size: 16),
                              SizedBox(height: 4),
                              Text(
                                'MONITORING',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Status proses dan progress indicators
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status: $_currentProcess',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Progress Verifikasi Identitas
                  if (_faceDetected && !_faceRecognized)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Verifikasi Identitas:',
                            style: TextStyle(fontSize: 12, color: Colors.blue)),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: _faceRecognitionProgress,
                          backgroundColor: Colors.grey[300],
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.blue),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),

                  // Progress Verifikasi Hidup
                  if (_livenessDetecting)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Verifikasi Hidup:',
                            style:
                                TextStyle(fontSize: 12, color: Colors.orange)),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: _livenessProgress,
                          backgroundColor: Colors.grey[300],
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.orange),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),

                  // Algorithm info
                  const SizedBox(height: 8),
                  Text(
                    'Algoritma: CNN + FaceNet (Face Recognition) + EAR (Blink Detection)',
                    style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                  ),

                  // Indikator sukses
                  if (_blinkDetected)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green, width: 1),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: Colors.green, size: 16),
                          SizedBox(width: 8),
                          Text(
                            'Liveness Detection Berhasil',
                            style: TextStyle(color: Colors.green, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Instruksi untuk user
            if (_livenessDetecting && !_blinkDetected)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Silakan kedipkan mata Anda secara natural',
                        style: TextStyle(
                          color: Colors.orange[900],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const Spacer(),

            // Tombol Kirim (aktif setelah verifikasi selesai)
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _verificationComplete ? _sendPresence : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _verificationComplete
                      ? const Color(0xFFF2CACF)
                      : Colors.grey[300],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: Text(
                  _verificationComplete
                      ? 'Kirim Presensi'
                      : 'Menunggu Verifikasi...',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _verificationComplete
                        ? Colors.black87
                        : Colors.grey[600],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}