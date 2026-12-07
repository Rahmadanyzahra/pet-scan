import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class CameraCaptureScreen extends StatefulWidget {
  final String userImageUrl;
  final String? userId; // when provided, capture will be sent as enrollment

  const CameraCaptureScreen({super.key, required this.userImageUrl, this.userId});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;

  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;

  @override
  void initState() {
    super.initState();
    _setupCameras();
  }

  Future<void> _setupCameras() async {
    WidgetsFlutterBinding.ensureInitialized();
    _cameras = await availableCameras();
    if (_cameras.isNotEmpty) {
      await _initializeCamera(_cameras[_selectedCameraIndex]);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No camera found')));
      }
    }
  }

  Future<void> _initializeCamera(CameraDescription camera) async {
    await _controller?.dispose(); // buang controller lama jika ada
    _controller = CameraController(
      camera,
      ResolutionPreset.high,
    );
    _initializeControllerFuture = _controller!.initialize();
    await _initializeControllerFuture;

    if (mounted) {
      setState(() {});
    }
  }

  void _onSwitchCamera() {
    if (_cameras.length > 1) {
      _selectedCameraIndex =
          (_selectedCameraIndex + 1) % _cameras.length; // toggle kamera
      _initializeCamera(_cameras[_selectedCameraIndex]);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Scaffold(
        body: Center(child: Text('Tidak ada kamera tersedia')),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFFFDFDF), // Warna pink sesuai permintaan
      appBar: AppBar(
        title: const Text('Rules', style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        actions: [
          if (_cameras.length > 1)
            IconButton(
              icon: const Icon(Icons.cameraswitch, color: Colors.black87),
              onPressed: _onSwitchCamera,
              tooltip: 'Switch Camera',
            ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              children: [
                // Background pink sudah pada scaffold

                // Lingkaran kamera diletakkan agak atas, dengan Positioned
                Positioned(
                  top: MediaQuery.of(context).size.height * 0.2, // geser ke atas
                  left: (MediaQuery.of(context).size.width / 2) - 150, // tengah horizontal (300/2 = 150)
                  child: ClipOval(
                    child: SizedBox(
                      width: 300, // ukuran lingkaran
                      height: 300,
                      child: CameraPreview(_controller!),
                    ),
                  ),
                ),

                // Border lingkaran putih pada posisi sama dengan preview
                Positioned(
                  top: MediaQuery.of(context).size.height * 0.2,
                  left: (MediaQuery.of(context).size.width / 2) - 150,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.8),
                        width: 4,
                      ),
                    ),
                  ),
                ),

                // Tombol Kirim di bagian bawah
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF5AFA8),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await _initializeControllerFuture;
                        final image = await _controller!.takePicture();
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(content: Text('Foto berhasil diambil — mengirim ke server...')),
                        );

                        // Upload to Firebase Storage first (if Firebase configured)

                        // Upload to Firebase Storage first (if Firebase configured)
                        String? downloadUrl;
                        try {
                          final uid = widget.userId ?? FirebaseAuth.instance.currentUser?.uid;
                          final fname = Uuid().v4() + '.jpg';
                          final refPath = uid != null ? 'users/$uid/faces/$fname' : 'temp/${fname}';
                          final ref = FirebaseStorage.instance.ref(refPath);
                          await ref.putFile(File(image.path));
                          downloadUrl = await ref.getDownloadURL();
                          // If this was an enrollment, update Firestore profile
                          if (widget.userId != null) {
                            await FirebaseFirestore.instance.collection('users').doc(widget.userId).update({
                              'profileImageUrl': downloadUrl,
                              'faceEnrolled': true,
                              'faceRegisteredAt': FieldValue.serverTimestamp()
                            });
                          }
                          messenger.showSnackBar(SnackBar(content: Text('Upload complete')));
                        } catch (e) {
                          // If upload fails continue, we'll still try calling the server with local file
                          messenger.showSnackBar(SnackBar(content: Text('Storage upload failed: $e')));
                        }

                        // Prepare auth token for server requests
                        final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
                        // Send to recognition server: enroll (userId + file) or recognize (fileUrl)
                        final endpoint = widget.userId != null ? '/enroll' : '/recognize';
                        final uri = Uri.parse('${const String.fromEnvironment('RECOG_SERVER', defaultValue: 'http://10.0.2.2:8080')}$endpoint');

                        if (widget.userId != null) {
                          // enroll via multipart + userId (server will persist embedding)
                          final request2 = http.MultipartRequest('POST', uri);
                          if (idToken != null) request2.headers['Authorization'] = 'Bearer $idToken';
                          request2.fields['userId'] = widget.userId!;
                          request2.files.add(await http.MultipartFile.fromPath('file', image.path));
                          final resp2 = await request2.send();
                          final body2 = await resp2.stream.bytesToString();
                          if (resp2.statusCode == 200) {
                            messenger.showSnackBar(SnackBar(content: Text('Enroll response: $body2')));
                          } else {
                            messenger.showSnackBar(SnackBar(content: Text('Enroll failed (${resp2.statusCode}): $body2')));
                          }
                        } else if (downloadUrl != null) {
                          // call /recognize with public download URL
                          final headers = {'Content-Type': 'application/json'};
                          if (idToken != null) headers['Authorization'] = 'Bearer $idToken';
                          final resp = await http.post(uri, headers: headers, body: '{"fileUrl":"$downloadUrl"}');
                          if (resp.statusCode == 200) {
                            messenger.showSnackBar(SnackBar(content: Text('Recognize result: ${resp.body}')));
                          } else {
                            messenger.showSnackBar(SnackBar(content: Text('Recognition failed: ${resp.statusCode}')));
                          }
                        } else {
                          // fallback: send direct multipart file to /recognize
                          final request3 = http.MultipartRequest('POST', uri);
                          if (idToken != null) request3.headers['Authorization'] = 'Bearer $idToken';
                          request3.files.add(await http.MultipartFile.fromPath('file', image.path));
                          final resp3 = await request3.send();
                          final body3 = await resp3.stream.bytesToString();
                          if (resp3.statusCode == 200) {
                            messenger.showSnackBar(SnackBar(content: Text('Recognize response: $body3')));
                          } else {
                            messenger.showSnackBar(SnackBar(content: Text('Recognize failed (${resp3.statusCode}): $body3')));
                          }
                        }
                      } catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
                    child: const Text(
                      'Kirim',
                      style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 18),
                    ),
                  ),
                ),
              ],
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}