import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _obscurePassword = true;

  final TextEditingController _fullnameController = TextEditingController();
  final TextEditingController _jabatanController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDE6E5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Back', style: TextStyle(color: Colors.black87)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Create Your Account',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ready to get started? Create an account and unlock all the features.',
                  style: TextStyle(fontSize: 14, color: Colors.black54, height: 1.4),
                ),
                const SizedBox(height: 30),

                _buildTextField('Enter full name', TextInputType.name, controller: _fullnameController),
                const SizedBox(height: 16),

                _buildTextField('Enter jabatan', TextInputType.text, controller: _jabatanController),
                const SizedBox(height: 16),

                _buildTextField('Enter email', TextInputType.emailAddress, controller: _emailController),
                const SizedBox(height: 16),

                TextField(
                  obscureText: _obscurePassword,
                  controller: _passwordController,
                  decoration: InputDecoration(
                    hintText: 'Enter password',
                    hintStyle: TextStyle(color: Colors.grey.shade600),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility,
                          color: Colors.grey.shade600),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: Colors.grey.shade400),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: Colors.pink.shade200),
                    ),
                    fillColor: Colors.white,
                    filled: true,
                  ),
                ),
                const SizedBox(height: 30),

                // Tombol Create Account - setelah sukses daftar langsung ke camera rules
                SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: ElevatedButton(
                    onPressed: () async {
                      final fullname = _fullnameController.text.trim();
                      final jabatan = _jabatanController.text.trim();
                      final email = _emailController.text.trim();
                      final password = _passwordController.text;

                      if (fullname.isEmpty || jabatan.isEmpty || email.isEmpty || password.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please fill name, jabatan, email and password')),
                        );
                        return;
                      }

                      final messenger = ScaffoldMessenger.of(context);
                      // show simple loading dialog
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (c) => const Center(child: CircularProgressIndicator()),
                      );

                      try {
                        final auth = FirebaseAuth.instance;
                        final firestore = FirebaseFirestore.instance;

                        final cred = await auth.createUserWithEmailAndPassword(email: email, password: password);
                        final uid = cred.user?.uid;
                        if (uid == null) throw Exception('Failed to create user');

                        // Save profile to Firestore
                        await firestore.collection('users').doc(uid).set({
                          'fullname': fullname,
                          'jabatan': jabatan,
                          'email': email,
                          'createdAt': FieldValue.serverTimestamp(),
                          'profileImageUrl': null,
                          'faceEnrolled': false,
                        });

                        if (mounted) Navigator.of(context).pop(); // dismiss loading

                        // navigate to camera rules, pass uid
                        if (mounted) {
                          Navigator.pushReplacementNamed(context, '/camera_rules', arguments: {
                            'userId': uid,
                            'userImageUrl': 'https://example.com/profile.jpg',
                          });
                        }
                      } on FirebaseAuthException catch (e) {
                        if (mounted) Navigator.of(context).pop();
                        messenger.showSnackBar(SnackBar(content: Text(e.message ?? 'Register failed')));
                      } catch (e) {
                        if (mounted) Navigator.of(context).pop();
                        messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF5AFA8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                    child: const Text(
                      'Create Account',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.black87),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // NOTE: We removed the explicit "Open the Camera" button because
                // the camera is now opened automatically after successful account creation.

                const SizedBox(height: 20),

                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: const Text.rich(
                      TextSpan(
                        text: 'Already have an account?',
                        style: TextStyle(color: Colors.black54),
                        children: [
                          TextSpan(
                            text: ' Log in',
                            style: TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String hintText, TextInputType keyboardType,
      {TextEditingController? controller}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey.shade600),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: Colors.pink.shade200),
        ),
        fillColor: Colors.white,
        filled: true,
      ),
    );
  }
}