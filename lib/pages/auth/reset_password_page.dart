import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pawpal/pages/auth/login_page.dart';
import 'package:pawpal/theme/theme.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final TextEditingController emailController = TextEditingController();
  bool isLoading = false;

  Future<void> sendVerificationEmail() async {
    final email = emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        _buildSnackBar(
          '⚠️ Masukkan email terlebih dahulu untuk reset password.',
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _buildSnackBar(
          '✅ Link reset password telah dikirim ke $email.\nSilakan cek email Anda.',
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(_buildSnackBar('❌ Gagal mengirim email: ${e.message}'));
    } finally {
      setState(() => isLoading = false);
    }
  }

  SnackBar _buildSnackBar(String message) {
    return SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFB9E3DB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF142B27), width: 2),
        ),
        child: Text(message, style: const TextStyle(color: Colors.black)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: false,
      body: Stack(
        children: [
          // 🌿 Background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFD8F3DC), Color(0xFF89BCB3)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // 🐾 Background paw prints
          ...[
            Positioned(
              top: 80,
              left: 40,
              child: Transform.rotate(
                angle: -0.3,
                child: Image.asset(
                  'assets/images/paw_bg.png',
                  width: 60,
                  opacity: const AlwaysStoppedAnimation(0.12),
                ),
              ),
            ),
            Positioned(
              top: -40,
              right: -20,
              child: Transform.rotate(
                angle: 0.4,
                child: Image.asset(
                  'assets/images/paw_bg.png',
                  width: 160,
                  opacity: const AlwaysStoppedAnimation(0.15),
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              left: 20,
              child: Transform.rotate(
                angle: 0.2,
                child: Image.asset(
                  'assets/images/paw_bg.png',
                  width: 100,
                  opacity: const AlwaysStoppedAnimation(0.15),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              right: -30,
              child: Transform.rotate(
                angle: -0.3,
                child: Image.asset(
                  'assets/images/paw_bg.png',
                  width: 220,
                  opacity: const AlwaysStoppedAnimation(0.18),
                ),
              ),
            ),
          ],

          // 🧩 Main content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      "Halo!!",
                      style: headingText.copyWith(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      "Selamat datang di PawPal",
                      style: bodyText.copyWith(
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // 🐶 Card container
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        Container(
                          width: double.infinity,
                          constraints: BoxConstraints(
                            minHeight:
                                MediaQuery.of(context).size.height * 0.55,
                          ),
                          margin: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            top: 200,
                          ),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF96B3AE,
                            ), // sama seperti login
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFF142B27),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: buildCardContent(),
                        ),

                        // 🐾 Dog image
                        Positioned(
                          top: 10,
                          child: Image.asset(
                            'assets/images/dog_login.png',
                            height: 250,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          'Lupa Kata Sandi',
          style: headingText.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 20),

        // ✉️ Input Email — pakai labelText agar bisa floating
        TextFormField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Email',
            filled: true,
            fillColor: white.withValues(alpha: 0.95),
            prefixIcon: const Icon(
              Icons.email_outlined,
              color: Color(0xFF142B27),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF142B27), width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF142B27), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFF142B27),
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 18,
              horizontal: 12,
            ),
          ),
          style: bodyText.copyWith(color: Colors.black),
        ),

        const SizedBox(height: 100),

        // 🔙 Back to login
        Align(
          alignment: Alignment.center,
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Kembali ke halaman masuk",
              style: bodyText.copyWith(
                color: const Color(0xFF142B27),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),

        const SizedBox(height: 70),

        // 🔘 Send button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isLoading ? null : sendVerificationEmail,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF142B27),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(vertical: 14.0),
            ),
            child: isLoading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'Kirim Link Reset',
                    style: buttonText.copyWith(
                      color: Colors.white,
                      fontSize: 16,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 16),

        // 🐾 Register link
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "Belum punya akun?",
              style: bodyText.copyWith(color: Colors.black),
            ),
            TextButton(
              onPressed: () {
                Navigator.pushNamed(context, '/register');
              },
              child: Text(
                'Daftar',
                style: bodyText.copyWith(
                  color: const Color(0xFF142B27),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
