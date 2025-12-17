import 'package:flutter/material.dart';
import 'package:pawpal/theme/theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pawpal/services/auth_service.dart';
import 'package:pawpal/pages/auth/splashscreen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AdminProfile extends StatefulWidget {
  const AdminProfile({super.key});
  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController =
      TextEditingController(); // email read-only dari Firestore
  bool _loading = true;
  String _uid = '';
  String _initialUsername = '';
  String? _initialProfileImageUrl;
  bool _editing = false;
  bool _showPassword = false; // kontrol visibilitas password

  // Cloudinary config
  static const String _cloudName = 'dy8jteyo5';
  static const String _uploadPreset = 'upload_pawpal';
  final ImagePicker _picker = ImagePicker();
  String? _profileImageUrl;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadUser();
      }
    });
  }

  Future<void> _loadUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    _uid = user.uid;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(_uid)
        .get();
    final data = doc.data() ?? {};
    _initialUsername = (data['username'] ?? '').toString();
    final emailFromDb = (data['email'] ?? user.email ?? '').toString();
    _profileImageUrl = data['profileImage'] as String?;
    _initialProfileImageUrl = _profileImageUrl;

    if (mounted) {
      _usernameController.text = _initialUsername;
      _emailController.text = emailFromDb;
      setState(() => _loading = false);
    }
  }

  Future<bool> _saveProfile() async {
    setState(() => _loading = true);
    final newUsername = _usernameController.text.trim();
    final newPassword = _passwordController.text.trim();
    try {
      final bool usernameChanged =
          newUsername.isNotEmpty && newUsername != _initialUsername;
      final bool passwordProvided =
          newPassword.isNotEmpty && newPassword != '********';
      final bool profileImageChanged =
          _profileImageUrl != _initialProfileImageUrl;

      // Jika tidak ada perubahan apapun
      if (!usernameChanged && !passwordProvided && !profileImageChanged) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak ada perubahan yang disimpan')),
          );
        }
        return false; // jangan simpan, tetap di mode edit
      }

      if (newUsername.isNotEmpty && newUsername != _initialUsername) {
        await FirebaseFirestore.instance.collection('users').doc(_uid).update({
          'username': newUsername,
        });
        _initialUsername = newUsername;
      }
      if (passwordProvided) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await user.updatePassword(newPassword);
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui')),
        );
        _passwordController.clear();
        _initialProfileImageUrl = _profileImageUrl;
      }
      return true;
    } on FirebaseAuthException catch (e) {
      String msg = 'Error: ${e.message}';
      if (e.code == 'requires-recent-login') {
        msg = 'Silakan login ulang, lalu coba ubah password kembali.';
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
      return false;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memperbarui profil: $e')));
      }
      return false;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showImageSourceDialog() async {
    if (!_editing) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Sumber Gambar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 800,
      );

      if (image != null) {
        await _uploadToCloudinary(image);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
      }
    }
  }

  Future<void> _uploadToCloudinary(XFile file) async {
    setState(() => _isUploadingImage = true);

    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
      );
      final req = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _uploadPreset
        ..files.add(await http.MultipartFile.fromPath('file', file.path));

      final res = await req.send();
      final body = await res.stream.bytesToString();

      if (res.statusCode == 200) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        final imageUrl = data['secure_url'] as String?;

        if (imageUrl != null) {
          // Perbarui Firestore
          await FirebaseFirestore.instance.collection('users').doc(_uid).update(
            {'profileImage': imageUrl},
          );

          setState(() {
            _profileImageUrl = imageUrl;
            _isUploadingImage = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Foto profil berhasil diupdate')),
            );
          }
        }
      } else {
        throw Exception('Upload failed with status: ${res.statusCode}');
      }
    } catch (e) {
      setState(() => _isUploadingImage = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal upload gambar: $e')));
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Widget _buildActionArea() {
    if (_loading) {
      return const CircularProgressIndicator(color: Color(0xFF4E7C73));
    }
    if (_editing) {
      return Column(
        children: [
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 40,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF142B27),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () async {
                    final ok = await _saveProfile();
                    if (ok && mounted) {
                      setState(() {
                        _editing = false;
                      });
                    }
                  },
                  child: const Text(
                    'SIMPAN',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              SizedBox(
                width: 120,
                height: 40,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _usernameController.text = _initialUsername;
                      _passwordController.clear();
                      _profileImageUrl = _initialProfileImageUrl;
                      _editing = false;
                    });
                  },
                  child: const Text(
                    'BATAL',
                    style: TextStyle(
                      color: Color(0xFF142B27),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      children: [
        const SizedBox(height: 24),
        SizedBox(
          width: 100,
          height: 40,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF142B27),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () {
              setState(() {
                _editing = true;
                _passwordController.text = '********';
              });
            },
            child: const Text(
              'EDIT',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: 140,
          height: 40,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFF142B27), width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            onPressed: () async {
              await AuthService().logout();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SplashScreen()),
                (route) => false,
              );
            },
            child: const Text(
              'KELUAR',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom + 100.0;

    final content = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pushReplacementNamed(context, '/admin_dashboard');
        }
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFFFFF),
                    Color(0xFFB9E3DB),
                    Color(0xFFB9E3DB),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // 🐾 Paw pattern
          Positioned(
            top: 120,
            left: 20,
            child: Transform.rotate(
              angle: -0.3,
              child: Opacity(
                opacity: 0.18,
                child: Image.asset('assets/images/paw_bg.png', width: 100),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            right: 40,
            child: Transform.rotate(
              angle: 0.4,
              child: Opacity(
                opacity: 0.12,
                child: Image.asset('assets/images/paw_bg.png', width: 80),
              ),
            ),
          ),

          // 📋 Konten utama
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🏷️ Header (tetap seperti sebelumnya)
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFFB9E3DB),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/images/logo_pawpal.png',
                        width: 40,
                        height: 40,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Profil",
                        style: headingText.copyWith(
                          fontSize: 22,
                          color: darkGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // 🔙 Tombol Back
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Color(0xFF142B27),
                        ),
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.pushReplacementNamed(
                              context,
                              '/admin_dashboard',
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 🌿 Card Profil
                Expanded(
                  child: ClipRect(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(bottom: bottomPadding + 20),
                      child: Center(
                        child: Container(
                          width: 350,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 30,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB9E3DB),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 5,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Foto profil
                              GestureDetector(
                                onTap: _showImageSourceDialog,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CircleAvatar(
                                      radius: 50,
                                      backgroundImage: _profileImageUrl != null
                                          ? NetworkImage(_profileImageUrl!)
                                          : const AssetImage(
                                                  'assets/images/default_profile.png',
                                                )
                                                as ImageProvider,
                                    ),
                                    if (_isUploadingImage)
                                      Container(
                                        width: 100,
                                        height: 100,
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    if (_editing && !_isUploadingImage)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.edit,
                                            color: Color(0xFF142B27),
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 25),

                              // Field Nama (username)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Nama",
                                  style: bodyText.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _usernameController,
                                enabled: _editing,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Colors.black26,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Field Email (read-only)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Email",
                                  style: bodyText.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _emailController,
                                enabled: false,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Colors.black26,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Field Password (dengan toggle show/hide saat editing)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Password Baru",
                                  style: bodyText.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                obscureText: !_showPassword,
                                controller: _passwordController,
                                enabled: _editing,
                                decoration: InputDecoration(
                                  hintText: _editing
                                      ? 'Masukkan password baru'
                                      : '********',
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  suffixIcon: _editing
                                      ? IconButton(
                                          onPressed: () {
                                            setState(() {
                                              _showPassword = !_showPassword;
                                            });
                                          },
                                          icon: Icon(
                                            _showPassword
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                            color: const Color(0xFF142B27),
                                          ),
                                        )
                                      : null,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: Colors.black26,
                                    ),
                                  ),
                                ),
                              ),

                              // Tombol Edit / Save / Cancel
                              _buildActionArea(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // padding bawah ditangani oleh scroll padding untuk menghindari konten tertutup
                // oleh BottomNavbar tingkat aplikasi saat disematkan
              ],
            ),
          ),

          // Navbar ditangani oleh Scaffold.bottomNavigationBar
        ],
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      extendBody: true,
      body: content,
      bottomNavigationBar: _buildAdminNavBar(),
    );
  }

  Widget _buildAdminNavBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFD9D9D9),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(
            icon: Icons.home,
            active: false,
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/admin_dashboard'),
          ),
          _navItem(
            icon: Icons.check_circle_outline,
            active: false,
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/verify_page'),
          ),
          _navItem(
            icon: Icons.pets,
            active: false,
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/manage_animals'),
          ),
          _navItem(icon: Icons.person_outline, active: true, onTap: () {}),
        ],
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF263230) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 26,
          color: active ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}
