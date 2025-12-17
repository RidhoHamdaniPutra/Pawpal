import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static String?
  lastError; // menyimpan pesan kesalahan terakhir (Bahasa Indonesia)

  // 🔹 REGISTER user
  Future<User?> registerWithEmail(
    String email,
    String password,
    String username,
  ) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = result.user;
      if (user == null) return null;

      // Pastikan state auth & token sudah segar sebelum tulis ke Firestore.
      // Berguna jika aturan Firestore membutuhkan token terbaru / App Check.
      try {
        await user.reload();
        await _auth.currentUser?.getIdToken(true);
      } catch (e) {
        debugPrint('Peringatan: gagal refresh token setelah membuat user: $e');
      }

      // ✅ Simpan data tambahan ke Firestore — retry beberapa kali sebelum rollback.
      const int maxAttempts = 3;
      int attempt = 0;
      while (true) {
        attempt++;
        try {
          await _firestore.collection('users').doc(user.uid).set({
            'uid': user.uid,
            'email': email,
            'username': username,
            'role': 'user',
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          break; // success
        } catch (e) {
          if (e is FirebaseException) {
            // Map beberapa kode error umum ke bahasa Indonesia.
            switch (e.code) {
              case 'permission-denied':
                lastError =
                    'Akses ditolak (permission-denied). Periksa aturan Firestore atau App Check.';
                break;
              case 'unavailable':
                lastError =
                    'Layanan Firestore sementara tidak tersedia. Coba lagi.';
                break;
              default:
                lastError =
                    'Gagal menulis data pengguna: ${e.message ?? e.code}';
            }
          } else {
            lastError = 'Kesalahan tak terduga saat menulis data pengguna: $e';
          }
          debugPrint(
            'Gagal menulis user ke Firestore (percobaan $attempt): $e',
          );
          if (attempt >= maxAttempts) {
            // Semua percobaan gagal; rollback untuk hindari akun auth tanpa data.
            try {
              await user.delete();
              debugPrint(
                'Rollback: user auth dihapus karena kegagalan Firestore.',
              );
            } catch (delErr) {
              debugPrint(
                'Gagal menghapus user setelah kegagalan Firestore: $delErr',
              );
            }
            return null;
          }

          // Refresh token + jeda sebelum retry (propagasi / App Check).
          try {
            await _auth.currentUser?.getIdToken(true);
          } catch (_) {}
          await Future.delayed(Duration(milliseconds: 500 * attempt));
        }
      }

      return user;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          lastError = 'Email sudah terdaftar. Gunakan email lain.';
          break;
        case 'invalid-email':
          lastError = 'Format email tidak valid.';
          break;
        case 'weak-password':
          lastError = 'Password terlalu lemah.';
          break;
        default:
          lastError = 'Gagal registrasi: ${e.message ?? e.code}';
      }
      debugPrint('FirebaseAuthException (register): ${e.code} - ${e.message}');
      return null;
    } catch (e) {
      lastError = 'Kesalahan tak terduga saat registrasi: $e';
      debugPrint('Error register: $e');
      return null;
    }
  }

  // 🔹 LOGIN user
  Future<User?> loginWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user != null) {
        await user.reload();
        await _auth.currentUser?.getIdToken(true);

        // Cek apakah user adalah admin dan pastikan role di Firestore benar
        if (email.toLowerCase() == 'admin@pawpal.com') {
          try {
            await _firestore.collection('users').doc(user.uid).set({
              'uid': user.uid,
              'email': email,
              'username': 'Admin',
              'role': 'admin',
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
            debugPrint('✅ Admin role set successfully');
          } catch (e) {
            debugPrint('⚠️ Failed to set admin role: $e');
          }
        }
      }

      return user;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
          lastError = 'Email atau password salah.';
          break;
        case 'user-not-found':
          lastError = 'Pengguna tidak ditemukan.';
          break;
        case 'too-many-requests':
          lastError = 'Terlalu banyak percobaan. Coba beberapa saat lagi.';
          break;
        default:
          lastError = 'Gagal login: ${e.message ?? e.code}';
      }
      debugPrint('FirebaseAuthException (login): ${e.code} - ${e.message}');
      return null;
    } catch (e) {
      lastError = 'Kesalahan tak terduga saat login: $e';
      debugPrint('Unexpected error (login): $e');
      return null;
    }
  }

  // 🔹 GET USER ROLE
  Future<String?> getUserRole(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return doc.data()?['role'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user role: $e');
      return null;
    }
  }

  // 🔹 LOGOUT user
  Future<void> logout() async {
    await _auth.signOut();
  }

  // tambahkan method untuk reset password yang dipanggil dari halaman
  Future<void> sendPasswordResetEmail(String email) async {
    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  }
}
