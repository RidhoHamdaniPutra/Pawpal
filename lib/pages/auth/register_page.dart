import 'package:flutter/material.dart';
import 'package:pawpal/services/auth_service.dart';
import 'package:pawpal/theme/theme.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();

  bool obscurePassword = true;
  bool obscureConfirm = true;
  bool isLoading = false; // tambahkan state loading

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: false,
      body: Stack(
        children: [
          // 🌈 Background gradient
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFD8F3DC), Color(0xFF89BCB3)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // 🐾 Paw background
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

          // 🌿 Konten utama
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

                    // 🐶 Stack gambar dan card
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        // 🧾 Card Register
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
                            color: const Color(0xFF96B3AE),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: darkGreen, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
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
                                'Buat Akun',
                                style: headingText.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(height: 20),

                              // 📧 Email
                              _buildInputField(
                                controller: emailController,
                                label: 'Email',
                                icon: Icons.email_outlined,
                              ),
                              const SizedBox(height: 16),

                              // 🔒 Password
                              _buildInputField(
                                controller: passwordController,
                                label: 'Kata Sandi',
                                icon: Icons.lock_outline,
                                isPassword: true,
                                obscureText: obscurePassword,
                                toggleVisibility: () {
                                  setState(
                                    () => obscurePassword = !obscurePassword,
                                  );
                                },
                              ),
                              const SizedBox(height: 16),

                              // 🔁 Confirm Password
                              _buildInputField(
                                controller: confirmController,
                                label: 'Konfirmasi Kata Sandi',
                                icon: Icons.lock_outline,
                                isPassword: true,
                                obscureText: obscureConfirm,
                                toggleVisibility: () {
                                  setState(
                                    () => obscureConfirm = !obscureConfirm,
                                  );
                                },
                              ),
                              const SizedBox(height: 16),

                              // 🧍 Username (ganti dari phone)
                              _buildInputField(
                                controller: usernameController,
                                label: 'Nama Pengguna',
                                icon: Icons.person_outline,
                                keyboardType: TextInputType.text,
                              ),
                              const SizedBox(height: 20),

                              // 🔘 Tombol Sign Up
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: isLoading
                                      ? null
                                      : () async {
                                          setState(() => isLoading = true);
                                          final email = emailController.text
                                              .trim();
                                          final pass = passwordController.text
                                              .trim();
                                          final confirm = confirmController.text
                                              .trim();
                                          final username = usernameController
                                              .text
                                              .trim();

                                          if (email.isEmpty ||
                                              pass.isEmpty ||
                                              confirm.isEmpty ||
                                              username.isEmpty) {
                                            setState(() => isLoading = false);
                                            _showSnack(
                                              '⚠️ Semua kolom wajib diisi',
                                            );
                                            return;
                                          }
                                          if (pass != confirm) {
                                            setState(() => isLoading = false);
                                            _showSnack(
                                              '❌ Password tidak cocok',
                                            );
                                            return;
                                          }

                                          try {
                                            final user = await AuthService()
                                                .registerWithEmail(
                                                  email,
                                                  pass,
                                                  username,
                                                );
                                            if (!mounted) return;
                                            if (user != null) {
                                              if (mounted) {
                                                _showSnack(
                                                  '✅ Registrasi berhasil, silakan login.',
                                                );
                                              }
                                              if (mounted) {
                                                await Future.delayed(
                                                  const Duration(seconds: 2),
                                                );
                                                if (mounted) {
                                                  Navigator.pushNamedAndRemoveUntil(
                                                    context,
                                                    '/login',
                                                    (route) => false,
                                                  );
                                                }
                                              }
                                            } else {
                                              if (mounted) {
                                                final msg =
                                                    AuthService.lastError ??
                                                    '❌ Registrasi gagal. Coba lagi.';
                                                _showSnack(msg);
                                              }
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              _showSnack(
                                                '❌ Terjadi kesalahan: $e',
                                              );
                                            }
                                          } finally {
                                            if (mounted) {
                                              setState(() => isLoading = false);
                                            }
                                          }
                                        },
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
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation(
                                              Colors.white,
                                            ),
                                          ),
                                        )
                                      : Text(
                                          'DAFTAR',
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

                              // ↩️ Back to Login
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Sudah punya akun?',
                                    style: bodyText.copyWith(
                                      color: Colors.black,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pushNamedAndRemoveUntil(
                                        context,
                                        '/login',
                                        (route) => false,
                                      );
                                    },
                                    child: Text(
                                      'Masuk',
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

                        // 🐶 Gambar atas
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

  // 🔹 Widget input field
  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? toggleVisibility,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword ? obscureText : false,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.95),
        prefixIcon: Icon(icon, color: darkGreen),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  obscureText ? Icons.visibility_off : Icons.visibility,
                  color: darkGreen,
                ),
                onPressed: toggleVisibility,
              )
            : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: darkGreen, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: darkGreen, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: darkGreen, width: 2),
        ),
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 3),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFB9E3DB),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: darkGreen, width: 2),
          ),
          child: Text(message, style: const TextStyle(color: Colors.black)),
        ),
      ),
    );
  }
}
