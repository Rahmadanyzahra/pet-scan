import 'package:flutter/material.dart';
import '../widgets/app_layout.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F0), // sangat muda pink
      body: SafeArea(
        child: AppLayout(
          child: Stack(
          children: [

            // Garis vertikal tipis pink muda di kiri
            Positioned(
              top: 0,
              left: 30,
              bottom: 0,
              child: Container(width: 2, color: const Color(0xFFF5D7D2)),
            ),

            // Logo dan tombol di tengah
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ResponsiveLogo(widthFactor: 0.8), // logo gambar responsif

                  const SizedBox(height: 30),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF5AFA8), // pink muda
                      padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    onPressed: () {
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                    child: const Text(
                      'Get Started',
                      style: TextStyle(fontSize: 18, color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

// Widget logo yang responsive (menggunakan gambar asset/logo Anda)
class ResponsiveLogo extends StatelessWidget {
  final double widthFactor; // default 40% dari lebar layar

  const ResponsiveLogo({super.key, this.widthFactor = 0.4});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final logoWidth = screenWidth * widthFactor;

    return Center(
      child: Image.asset(
        'assets/images/logo.png',
        width: logoWidth,
        fit: BoxFit.contain,
      ),
    );
  }
}