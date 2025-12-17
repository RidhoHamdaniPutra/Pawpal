import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pawpal/pages/auth/login_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pawpal/pages/admin/admin_dashboard.dart';
import 'package:pawpal/pages/user/home_page.dart';
import 'package:pawpal/theme/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  int currentStage = 0;
  Timer? _t1;
  Timer? _t2;
  Timer? _delayed;

  @override
  void initState() {
    super.initState();

    // Urutan animasi fade - simpan reference agar bisa dibatalkan di dispose
    _t1 = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() => currentStage = 1);
    });

    _t2 = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() => currentStage = 2);
    });

    // Cek status login dan role user
    _delayed = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _checkLoginAndRedirect();
    });
  }

  @override
  void dispose() {
    _t1?.cancel();
    _t2?.cancel();
    _delayed?.cancel();
    super.dispose();
  }

  Future<void> _checkLoginAndRedirect() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final emailLower = (user.email ?? '').toLowerCase();

      // Sudah login, cek role di Firestore
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      String role = data != null && data['role'] != null
          ? data['role'] as String
          : 'user';

      // Jika akun admin tapi role belum terset, paksa set admin
      if (emailLower == 'admin@pawpal.com' && role != 'admin') {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .set({
                'uid': user.uid,
                'email': user.email,
                'username': data?['username'] ?? 'Admin',
                'role': 'admin',
                'updatedAt': FieldValue.serverTimestamp(),
              }, SetOptions(merge: true));
          role = 'admin';
        } catch (e) {
          debugPrint('⚠️ Gagal menyetel role admin di splash: $e');
        }
      }

      debugPrint('🔍 Splash - User UID: ${user.uid}');
      debugPrint('🔍 Splash - User Email: ${user.email}');
      debugPrint('🔍 Splash - User Role: $role');
      debugPrint('🔍 Splash - Firestore Data: $data');
      if (!mounted) return;
      if (role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboard()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      }
    }
    // Jika belum login, tetap di splash sampai user klik tombol
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // Latar belakang gradasi
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFD8F3DC), Color(0xFF89BCB3)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            // Paw background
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

            // Tahap 1 — logo besar
            AnimatedOpacity(
              duration: const Duration(seconds: 1),
              opacity: currentStage == 1 ? 1 : 0,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/images/logo_pawpal.png', height: 150),
                    const SizedBox(height: 20),
                    Text(
                      'PawPal',
                      style: headingText.copyWith(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Selamat Datang', style: bodyText),
                  ],
                ),
              ),
            ),

            // Tahap 2 — konten utama + tombol
            AnimatedOpacity(
              duration: const Duration(seconds: 1),
              opacity: currentStage == 2 ? 1 : 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Temukan Sahabat\nBerbulu Impianmu!',
                      textAlign: TextAlign.center,
                      style: headingText.copyWith(
                        fontSize: 35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Image.asset(
                      'assets/images/cat_splash.png',
                      height: 420,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Temukan hewan lucu yang menunggu rumah baru mereka dan jadikan harimu lebih ceria.',
                      textAlign: TextAlign.center,
                      style: bodyText.copyWith(color: darkGray),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: () {
                        // Jika user sudah login, tidak perlu ke login page lagi
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null) {
                          // Sudah login, cek role dan redirect (fallback)
                          _checkLoginAndRedirect();
                        } else {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: darkGreen,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 50,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Text('MULAI', style: buttonText),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
