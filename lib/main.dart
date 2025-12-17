import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:pawpal/pages/user/home_page.dart';
import 'package:pawpal/pages/user/my_uploads_page.dart';
import 'package:pawpal/pages/user/favorite_page.dart';
import 'package:pawpal/pages/user/profile_page.dart';
import 'package:pawpal/pages/auth/splashscreen.dart';
import 'package:pawpal/pages/auth/login_page.dart';
import 'package:pawpal/pages/auth/register_page.dart';
import 'package:pawpal/pages/admin/admin_dashboard.dart';
import 'package:pawpal/pages/admin/admin_profile.dart';
import 'package:pawpal/pages/admin/verify_page.dart';
import 'package:pawpal/pages/admin/manage_animals.dart';
import 'package:pawpal/theme/theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  // Aktivasi Firebase App Check (mode debug). Pastikan hanya untuk pengembangan.
  // Untuk produksi ganti ke provider default / safety net.
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider: AndroidProvider.debug,
      appleProvider: AppleProvider.debug,
    );
    // Anda bisa melihat token debug di log lalu daftarkan di Firebase Console jika diperlukan.
  } catch (e) {
    // Tidak fatal, lanjutkan aplikasi.
    debugPrint('Gagal mengaktifkan App Check: $e');
  }
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PawPal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: mint,
        colorScheme: ColorScheme.fromSeed(
          seedColor: darkGreen,
          primary: darkGreen,
          secondary: greenSoft,
        ),
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const LoginPage(),
        '/register': (_) => const RegisterPage(),
        '/home': (_) => const HomePage(),
        '/upload': (_) => const MyUploadsPage(),
        '/favorite': (_) =>
            FavoritePage(pets: const [], onToggleFavorite: (_) {}),
        '/profile': (_) => const ProfilePage(),
        '/admin_dashboard': (_) => const AdminDashboard(),
        '/admin_profile': (_) => const AdminProfile(),
        '/verify_page': (_) => const VerifyPage(),
        '/manage_animals': (_) => const ManageAnimalsPage(),
      },
    );
  }
}
