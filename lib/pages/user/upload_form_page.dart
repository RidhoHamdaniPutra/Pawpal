import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:pawpal/theme/theme.dart';
import 'package:pawpal/services/location_service.dart';
import 'package:pawpal/widgets/map_picker_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:latlong2/latlong.dart';

class UploadFormPage extends StatefulWidget {
  const UploadFormPage({super.key});

  @override
  State<UploadFormPage> createState() => _UploadFormPageState();
}

class _UploadFormPageState extends State<UploadFormPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _ownerNameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _waCtrl = TextEditingController();
  final TextEditingController _igCtrl = TextEditingController();

  String? _selectedSpecies;
  String? _selectedVaccinationStatus;
  int _step = 1; // 1 untuk pet data, 2 untuk owner contact
  LatLng? _selectedLocationLatLng;
  String? _selectedLocationCity;

  // Tracking field errors untuk styling
  final Set<String> _errorFields = {};

  static const String _cloudName = 'dy8jteyo5';
  static const String _uploadPreset = 'upload_pawpal';

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _pickedImages = [];
  final List<String> _imageUrls = [];
  bool _isUploading = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Auto-fill email dari Firebase Auth
      _emailCtrl.text = user.email ?? '';

      // Ambil lokasi saat ini secara otomatis
      final position = await LocationService.getCurrentLocation();
      if (position != null) {
        _selectedLocationLatLng = LatLng(position.latitude, position.longitude);
        final cityName = await LocationService.getCityNameFromPosition(
          position,
        );
        if (mounted) {
          setState(() {
            _selectedLocationCity = cityName;
            _locationController.text = cityName ?? 'Lokasi Dipilih';
          });
        }
      }

      // Ambil semua data kontak dari Firestore
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists && mounted) {
          final data = doc.data();
          // Prioritas: username > name > email
          _ownerNameCtrl.text =
              data?['username'] ?? data?['name'] ?? user.email ?? '';

          // Ambil data kontak jika tersedia
          final contact = data?['contact'] as Map<String, dynamic>?;
          if (contact != null) {
            _phoneCtrl.text = contact['phone'] ?? '';
            _waCtrl.text = contact['whatsapp'] ?? '';
            _igCtrl.text = contact['instagram'] ?? '';
          }
        }
      } catch (e) {
        debugPrint('Error loading user data: $e');
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _priceController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _descriptionController.dispose();
    _ownerNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _waCtrl.dispose();
    _igCtrl.dispose();
    super.dispose();
  }

  Future<void> _showImageSourceDialog() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Sumber Foto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickFromCamera();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickFromGallery();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFromCamera() async {
    final XFile? img = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
      maxWidth: 1500,
    );
    if (img != null && mounted) {
      setState(() {
        _pickedImages.add(img);
        _isUploading = true;
      });
      final url = await _uploadToCloudinary(img);
      if (mounted) {
        setState(() {
          if (url != null) {
            _imageUrls.add(url);
          }
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _pickFromGallery() async {
    final List<XFile> imgs = await _picker.pickMultiImage(
      imageQuality: 80,
      maxWidth: 1500,
    );
    if (imgs.isNotEmpty && mounted) {
      setState(() {
        _pickedImages.addAll(imgs);
        _isUploading = true;
      });
      // Unggah semua gambar
      List<String> uploadedUrls = [];
      for (var img in imgs) {
        final url = await _uploadToCloudinary(img);
        if (url != null) {
          uploadedUrls.add(url);
        }
      }
      // Set semua URL sekaligus setelah selesai
      if (mounted) {
        setState(() {
          _imageUrls.addAll(uploadedUrls);
          _isUploading = false;
        });
      }
    }
  }

  Future<String?> _uploadToCloudinary(XFile file) async {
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
        return data['secure_url'] as String?;
      }
    } catch (e) {
      debugPrint('Upload error: $e');
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState?.validate() != true) return;

    if (_imageUrls.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Foto belum terunggah')));
      return;
    }

    if (_selectedLocationCity == null || _selectedLocationCity!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pilih lokasi dari peta')));
      return;
    }

    setState(() => _submitting = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final payload = <String, dynamic>{
        'name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'species': _selectedSpecies,
        'price': _priceController.text.trim(),
        'vaccinationStatus': _selectedVaccinationStatus,
        'age': _ageController.text.trim(),
        'weight': _weightController.text.trim(),
        'description': _descriptionController.text.trim(),
        'imageUrl': _imageUrls.isNotEmpty ? _imageUrls.first : null,
        'imageUrls': _imageUrls,
        'ownerName': _ownerNameCtrl.text.trim(),
        'contact': {
          'email': _emailCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'whatsapp': _waCtrl.text.trim(),
          'instagram': _igCtrl.text.trim(),
        },
        'status': 'pending',
        'ownerId': uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add location coordinates if available
      if (_selectedLocationLatLng != null) {
        payload['locationCoordinates'] = {
          'latitude': _selectedLocationLatLng!.latitude,
          'longitude': _selectedLocationLatLng!.longitude,
        };
      }

      await FirebaseFirestore.instance.collection('pets').add(payload);

      if (!mounted) return;
      setState(() => _submitting = false);

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Berhasil!'),
          content: const Text(
            'Pet berhasil diupload. Menunggu persetujuan admin.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop(); // Kembali ke unggahan saya
              },
              child: const Text('Oke'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          if (Navigator.canPop(context)) {
            Navigator.pop(context);
          } else {
            Navigator.pushReplacementNamed(context, '/home');
          }
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: Stack(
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

            SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🏷️ Header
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
                          "Unggah Hewan",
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
                            Navigator.pop(context);
                          },
                        ),
                      ],
                    ),
                  ),

                  Flexible(
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      constraints: BoxConstraints(
                        maxHeight: _step == 1
                            ? MediaQuery.of(context).size.height * 0.80
                            : MediaQuery.of(context).size.height * 0.60,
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
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_step == 1) ...[
                                // STEP 1: DATA HEWAN
                                // Pemilih gambar multiple
                                SizedBox(
                                  height: 80,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _pickedImages.length + 1,
                                    itemBuilder: (context, index) {
                                      if (index == _pickedImages.length) {
                                        // Tombol tambah
                                        return GestureDetector(
                                          onTap: _showImageSourceDialog,
                                          child: Container(
                                            width: 80,
                                            height: 80,
                                            margin: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(0xFF142B27),
                                                width: 2,
                                              ),
                                            ),
                                            child: _isUploading
                                                ? const Center(
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                  )
                                                : const Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .add_photo_alternate,
                                                        color: Color(
                                                          0xFF142B27,
                                                        ),
                                                        size: 20,
                                                      ),
                                                      SizedBox(height: 2),
                                                      Text(
                                                        "+ Foto",
                                                        style: TextStyle(
                                                          fontSize: 8,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        );
                                      }

                                      // Tampilkan gambar
                                      return Stack(
                                        children: [
                                          Container(
                                            width: 80,
                                            height: 80,
                                            margin: const EdgeInsets.only(
                                              right: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(0xFF142B27),
                                                width: 2,
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: _imageUrls.length > index
                                                ? Image.network(
                                                    _imageUrls[index],
                                                    fit: BoxFit.cover,
                                                    loadingBuilder:
                                                        (
                                                          context,
                                                          child,
                                                          loadingProgress,
                                                        ) {
                                                          if (loadingProgress ==
                                                              null) {
                                                            return child;
                                                          }
                                                          return const Center(
                                                            child:
                                                                CircularProgressIndicator(
                                                                  strokeWidth:
                                                                      2,
                                                                ),
                                                          );
                                                        },
                                                  )
                                                : Image.file(
                                                    File(
                                                      _pickedImages[index].path,
                                                    ),
                                                    fit: BoxFit.cover,
                                                  ),
                                          ),
                                          Positioned(
                                            top: 2,
                                            right: 10,
                                            child: GestureDetector(
                                              onTap: () {
                                                if (mounted) {
                                                  setState(() {
                                                    _pickedImages.removeAt(
                                                      index,
                                                    );
                                                    if (_imageUrls.length >
                                                        index) {
                                                      _imageUrls.removeAt(
                                                        index,
                                                      );
                                                    }
                                                  });
                                                }
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  2,
                                                ),
                                                decoration: const BoxDecoration(
                                                  color: Colors.red,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.close,
                                                  size: 14,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),

                                const SizedBox(height: 8),

                                _buildTextField(
                                  "Nama Hewan",
                                  _nameController,
                                  fieldName: 'nama',
                                ),
                                const SizedBox(height: 8),
                                // Field lokasi dengan tombol peta
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Lokasi',
                                      style: bodyText.copyWith(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _locationController,
                                            readOnly: true,
                                            decoration: InputDecoration(
                                              hintText:
                                                  'Pilih lokasi dari peta',
                                              filled: true,
                                              fillColor: Colors.white,
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                borderSide: BorderSide(
                                                  color:
                                                      _errorFields.contains(
                                                        'lokasi',
                                                      )
                                                      ? Colors.red
                                                      : Colors.black12,
                                                ),
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 12,
                                                  ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton.icon(
                                          onPressed: () async {
                                            await showDialog(
                                              context: context,
                                              builder: (ctx) => MapPickerDialog(
                                                initialLocation:
                                                    _selectedLocationLatLng,
                                                onLocationSelected:
                                                    (latLng, cityName) {
                                                      setState(() {
                                                        _selectedLocationLatLng =
                                                            latLng;
                                                        _selectedLocationCity =
                                                            cityName;
                                                        _locationController
                                                                .text =
                                                            cityName;
                                                        _errorFields.remove(
                                                          'lokasi',
                                                        );
                                                      });
                                                    },
                                              ),
                                            );
                                          },
                                          icon: const Icon(Icons.map),
                                          label: const Text('Peta'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xFF2B8F7A,
                                            ),
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                // Row: Jenis dan Harga
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildDropdown(
                                        "Jenis",
                                        _selectedSpecies,
                                        [
                                          'Kucing',
                                          'Anjing',
                                          'Kelinci',
                                          'Hamster',
                                        ],
                                        (v) => setState(
                                          () => _selectedSpecies = v,
                                        ),
                                        fieldName: 'jenis',
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildTextField(
                                        "Harga (Rp)",
                                        _priceController,
                                        fieldName: 'harga',
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                _buildDropdown(
                                  "Status Vaksinasi",
                                  _selectedVaccinationStatus,
                                  ['Sudah Vaksin', 'Belum Vaksin'],
                                  (v) => setState(
                                    () => _selectedVaccinationStatus = v,
                                  ),
                                  fieldName: 'vaksin',
                                ),
                                const SizedBox(height: 8),

                                // Row: Umur dan Berat
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        "Umur (bulan)",
                                        _ageController,
                                        fieldName: 'umur',
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildTextField(
                                        "Berat (kg)",
                                        _weightController,
                                        fieldName: 'berat',
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),

                                _buildTextField(
                                  "Deskripsi",
                                  _descriptionController,
                                  fieldName: 'deskripsi',
                                  maxLines: 2,
                                ),

                                const SizedBox(height: 16),

                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF142B27),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                    ),
                                    onPressed: () {
                                      _errorFields.clear();

                                      // Validasi manual dan collect error fields
                                      bool hasError = false;

                                      if (_imageUrls.isEmpty) {
                                        hasError = true;
                                      }
                                      if (_nameController.text.trim().isEmpty) {
                                        _errorFields.add('nama');
                                        hasError = true;
                                      }
                                      if (_locationController.text
                                          .trim()
                                          .isEmpty) {
                                        _errorFields.add('lokasi');
                                        hasError = true;
                                      }
                                      if (_selectedSpecies == null) {
                                        _errorFields.add('jenis');
                                        hasError = true;
                                      }
                                      if (_priceController.text
                                          .trim()
                                          .isEmpty) {
                                        _errorFields.add('harga');
                                        hasError = true;
                                      }
                                      if (_selectedVaccinationStatus == null) {
                                        _errorFields.add('vaksin');
                                        hasError = true;
                                      }
                                      if (_ageController.text.trim().isEmpty) {
                                        _errorFields.add('umur');
                                        hasError = true;
                                      }
                                      if (_weightController.text
                                          .trim()
                                          .isEmpty) {
                                        _errorFields.add('berat');
                                        hasError = true;
                                      }
                                      if (_descriptionController.text
                                          .trim()
                                          .isEmpty) {
                                        _errorFields.add('deskripsi');
                                        hasError = true;
                                      }

                                      if (hasError) {
                                        setState(() {});
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Foto pet harus diunggah dan semua data harus diisi',
                                            ),
                                          ),
                                        );
                                      } else {
                                        setState(() => _step = 2);
                                      }
                                    },
                                    child: const Text(
                                      'LANJUT',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ] else if (_step == 2) ...[
                                // STEP 2: OWNER CONTACT
                                Text(
                                  "Kontak Pemilik",
                                  style: headingText.copyWith(
                                    fontSize: 20,
                                    color: darkGreen,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                _buildTextField(
                                  "Nama Pemilik",
                                  _ownerNameCtrl,
                                  keyboardType: TextInputType.name,
                                ),
                                _buildTextField(
                                  "Email",
                                  _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                _buildTextField(
                                  "No. HP",
                                  _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                ),
                                _buildTextField(
                                  "WhatsApp",
                                  _waCtrl,
                                  keyboardType: TextInputType.phone,
                                ),
                                _buildTextField("Instagram", _igCtrl),

                                const SizedBox(height: 12),

                                // Buttons: Kembali dan Upload
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 48,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.grey,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                            ),
                                          ),
                                          onPressed: () {
                                            setState(() => _step = 1);
                                          },
                                          child: const Text(
                                            'KEMBALI',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: SizedBox(
                                        height: 48,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(
                                              0xFF142B27,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(24),
                                            ),
                                          ),
                                          onPressed: _submitting
                                              ? null
                                              : _handleSubmit,
                                          child: _submitting
                                              ? const CircularProgressIndicator(
                                                  color: Colors.white,
                                                  strokeWidth: 2,
                                                )
                                              : const Text(
                                                  'UNGGAH',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    String fieldName = '',
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    final isError = _errorFields.contains(fieldName);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: bodyText.copyWith(
              color: const Color(0xFF142B27),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: const TextStyle(fontSize: 14, color: Color(0xFF142B27)),
            onChanged: (value) {
              if (_errorFields.contains(fieldName)) {
                setState(() {
                  _errorFields.remove(fieldName);
                });
              }
            },
            validator: (v) => null,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              errorMaxLines: 1,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: isError ? Colors.red : const Color(0xFF142B27),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: isError ? Colors.red : const Color(0xFF142B27),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: isError ? Colors.red : const Color(0xFF142B27),
                  width: 2,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.red, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String? value,
    List<String> items,
    Function(String?) onChanged, {
    String fieldName = '',
  }) {
    final isError = _errorFields.contains(fieldName);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: bodyText.copyWith(
              color: const Color(0xFF142B27),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isError ? Colors.red : const Color(0xFF142B27),
                width: 1.5,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 0.1,
                ),
                hint: const Text('Pilih', style: TextStyle(fontSize: 14)),
                style: const TextStyle(fontSize: 14, color: Color(0xFF142B27)),
                items: items
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (v) {
                  onChanged(v);
                  if (_errorFields.contains(fieldName)) {
                    setState(() {
                      _errorFields.remove(fieldName);
                    });
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
