import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDE6E5), // pink sangat muda
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [

              // Welcome Text
              const Text(
                'Welcome',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 16),

              // Description
              const Text(
                'Hi!\nWe\'re ready to help you manage your attendance\neasily and efficiently.\nThe choice is yours: Sign in or create an account.',
                style: TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 30),

              // Logo image responsive
              const ResponsiveLogo(widthFactor: 0.6),  // 60% layar

              const SizedBox(height: 40),

              // Create Account button
              SizedBox(
                width: double.infinity,
                height: 45,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/register'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF5AFA8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text(
                    'Create Account',
                    style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Log in button (outline)
              SizedBox(
                width: double.infinity,
                height: 45,
                child: OutlinedButton(
                  onPressed: () => Navigator.pushNamed(context, '/login_user'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.black87),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text(
                    'Log in',
                    style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),

              const Spacer(),

              // Admin Login text
              GestureDetector(
                onTap: () {
                },
                child: const Text(
                  'You are admin, Log in here!',
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class ResponsiveLogo extends StatelessWidget {
  final double widthFactor; // persen lebar layar yang dipakai untuk logo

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