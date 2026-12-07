import 'package:flutter/material.dart';
import 'camera_capture_screen.dart';  // Pastikan path ini sesuai struktur folder Anda
class CameraRulesScreen extends StatelessWidget {
  final String userImageUrl;
  final String? userId;

  const CameraRulesScreen({super.key, required this.userImageUrl, this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFDFDF), // pink lembut
      appBar: AppBar(
        title: const Text('Rules', style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            const Text(
              'Login Pengguna telah berhasil dibuat, lalu daftarkan wajah Anda untuk mengaktifkan fitur ID wajah',
              style: TextStyle(color: Colors.black87, fontSize: 16),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            // Foto profil bundled bulat (gambar profil)
            CircleAvatar(
              radius: 75,
              backgroundImage: NetworkImage(userImageUrl),
            ),

            const SizedBox(height: 24),

            const Text(
              '1. Pastikan Pencahayaan yang Baik\nPastikan Anda berada di area yang terang agar wajah terdeteksi dengan baik',
              style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
              textAlign: TextAlign.left,
            ),

            const SizedBox(height: 12),

            const Text(
              '2. Isi Lurus Kamera Anda\nPegang ponsel Anda setinggi mata dan lihat langsung ke kamera',
              style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.5),
              textAlign: TextAlign.left,
            ),

            const Spacer(),

                ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5AFA8),
                minimumSize: const Size(double.infinity, 50),
                shape:
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => CameraCaptureScreen(userImageUrl: userImageUrl, userId: userId)),
                );
              },
              child: const Text('Buka Kamera',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}