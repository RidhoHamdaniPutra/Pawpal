import 'package:flutter/material.dart';
// diperlukan untuk type FirebaseAuthException di catch clauses
import 'package:firebase_auth/firebase_auth.dart';
// agar referensi HomePage dikenali
import 'package:pawpal/pages/user/home_page.dart';
import 'package:pawpal/pages/admin/admin_dashboard.dart';
import 'package:pawpal/pages/auth/register_page.dart';
import 'package:pawpal/pages/auth/reset_password_page.dart';
import 'package:pawpal/services/auth_service.dart';
import 'package:pawpal/theme/theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool obscurePassword = true;
  bool isLoading = false;

  Future<void> _handleLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          content: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: warningLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: darkGreen, width: 2),
            ),
            child: const Text(
              'Email dan kata sandi wajib diisi',
              style: TextStyle(color: Colors.black),
            ),
          ),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final authService = AuthService();
      final user = await authService.loginWithEmail(email, password);
      if (user != null && mounted) {
        await user.reload();

        // Tunggu sedikit agar Firestore selesai update (untuk kasus admin)
        await Future.delayed(const Duration(milliseconds: 500));

        // Cek role user
        final role = await authService.getUserRole(user.uid);
        debugPrint('User UID: ${user.uid}');
        debugPrint('User Role: $role');
        await Future.delayed(const Duration(milliseconds: 200));

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            duration: const Duration(seconds: 2),
            content: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: warningLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: darkGreen, width: 2),
              ),
              child: const Text(
                'Login berhasil!',
                style: TextStyle(color: Colors.black),
              ),
            ),
          ),
        );

        // Redirect berdasarkan role
        if (role == 'admin') {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const AdminDashboard()),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomePage()),
          );
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            content: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: warningLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: darkGreen, width: 2),
              ),
              child: const Text(
                'Login gagal, Periksa email dan kata sandi Anda.',
                style: TextStyle(color: Colors.black),
              ),
            ),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Login gagal: ${e.message ?? "Terjadi kesalahan"}'),
        ),
      );
    } catch (e, st) {
      debugPrint('Auth error: $e');
      debugPrint('$st');
      rethrow;
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: false,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [mint, greenSoft],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Background paw prints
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

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      "Halo!!",
                      style: headingText.copyWith(fontSize: 32, color: black),
                    ),
                    Text(
                      "Selamat datang di PawPal",
                      style: bodyText.copyWith(fontSize: 16, color: black),
                    ),
                    const SizedBox(height: 10),

                    // Form Container
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        // Login form card with stroke
                        Container(
                          margin: const EdgeInsets.only(
                            left: 24,
                            right: 24,
                            top: 200,
                          ),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFF96B3AE),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFF142B27),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 20),
                              Text(
                                'Masuk',
                                style: headingText.copyWith(
                                  fontSize: 20,
                                  color: black,
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextField(
                                controller: emailController,
                                decoration: InputDecoration(
                                  labelText: 'Email',
                                  filled: true,
                                  fillColor: white.withValues(alpha: 0.95),
                                  prefixIcon: const Icon(Icons.email_outlined),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Password
                              TextField(
                                controller: passwordController,
                                obscureText: obscurePassword,
                                decoration: InputDecoration(
                                  labelText: 'Kata Sandi',
                                  filled: true,
                                  fillColor: white.withValues(alpha: 0.95),
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      obscurePassword
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                    ),
                                    onPressed: () => setState(
                                      () => obscurePassword = !obscurePassword,
                                    ),
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),

                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ResetPasswordPage(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Lupa Kata Sandi?',
                                    style: bodyText.copyWith(
                                      color: darkGreen,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 100),

                              // Login Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: isLoading ? null : _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: darkGreen,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14.0,
                                    ),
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
                                      : Text('MASUK', style: buttonText),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Register Prompt
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Belum punya akun?",
                                    style: bodyText.copyWith(color: black),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const RegisterPage(),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      'Daftar',
                                      style: bodyText.copyWith(
                                        color: darkGreen,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Dog Image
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
}
