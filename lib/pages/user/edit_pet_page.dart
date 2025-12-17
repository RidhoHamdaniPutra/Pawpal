import 'dart:convert';
import 'package:http/http.dart' as http show MultipartFile, MultipartRequest;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pawpal/theme/theme.dart';
import 'package:pawpal/widgets/map_picker_dialog.dart';
import 'package:latlong2/latlong.dart';

class EditPetPage extends StatefulWidget {
  final String petId;

  const EditPetPage({super.key, required this.petId});

  @override
  State<EditPetPage> createState() => _EditPetPageState();
}

class _EditPetPageState extends State<EditPetPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _locationController;
  late TextEditingController _priceController;
  late TextEditingController _ageController;
  late TextEditingController _weightController;
  late TextEditingController _descriptionController;
  late TextEditingController _ownerNameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _waCtrl;
  late TextEditingController _igCtrl;

  String? _selectedSpecies;
  String? _selectedVaccinationStatus;
  int _step = 1; // 1 untuk pet data + foto, 2 untuk owner contact
  bool _submitting = false;
  LatLng? _selectedLocationLatLng;
  String? _selectedLocationCity;

  static const String _cloudName = 'dy8jteyo5';
  static const String _uploadPreset = 'upload_pawpal';

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _pickedImages = [];
  late List<String> _imageUrls;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _locationController = TextEditingController();
    _priceController = TextEditingController();
    _ageController = TextEditingController();
    _weightController = TextEditingController();
    _descriptionController = TextEditingController();
    _ownerNameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _waCtrl = TextEditingController();
    _igCtrl = TextEditingController();
    _imageUrls = [];
    _loadPetDataFromFirestore();
    _loadUserData();
  }

  Future<void> _loadPetDataFromFirestore() async {
    try {
      debugPrint('Loading pet data for petId: ${widget.petId}');
      final doc = await FirebaseFirestore.instance
          .collection('pets')
          .doc(widget.petId)
          .get();

      debugPrint('Document exists: ${doc.exists}');
      if (doc.exists) {
        final data = doc.data()!;
        debugPrint('Pet data loaded: ${data.keys.toList()}');
        if (mounted) {
          setState(() {
            // Data hewan
            _nameController.text = data['name'] ?? '';
            _locationController.text = data['location'] ?? '';
            _priceController.text = data['price']?.toString() ?? '';
            _ageController.text = data['age']?.toString() ?? '';
            _weightController.text = data['weight']?.toString() ?? '';
            _descriptionController.text = data['description'] ?? '';
            _selectedSpecies = data['species'];
            _selectedVaccinationStatus = data['vaccinationStatus'];
            _imageUrls = List<String>.from(
              data['imageUrls'] as List<dynamic>? ?? [],
            );

            // Load koordinat lokasi jika ada
            final locationData =
                data['locationCoordinates'] as Map<String, dynamic>?;
            if (locationData != null) {
              final lat = locationData['latitude'] as double?;
              final lng = locationData['longitude'] as double?;
              if (lat != null && lng != null) {
                _selectedLocationLatLng = LatLng(lat, lng);
                _selectedLocationCity = data['location'];
              }
            }

            // Contact data dari pet document
            _ownerNameCtrl.text = data['ownerName'] ?? '';
            final contact = data['contact'] as Map<String, dynamic>?;
            if (contact != null) {
              _emailCtrl.text = contact['email'] ?? '';
              _phoneCtrl.text = contact['phone'] ?? '';
              _waCtrl.text = contact['whatsapp'] ?? '';
              _igCtrl.text = contact['instagram'] ?? '';
            }
          });
          debugPrint('Pet data loaded successfully');
        }
      } else {
        debugPrint('Pet document does not exist for id: ${widget.petId}');
      }
    } catch (e) {
      debugPrint('Error loading pet data from Firestore: $e');
    }
  }

  Future<void> _loadUserData() async {
    // Data sudah dimuat dari dokumen pet di _loadPetDataFromFirestore()
    // Method ini hanya sebagai fallback jika data tidak ada di dokumen pet
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Hanya load dari user document jika belum ada data dari pet document
      if (_ownerNameCtrl.text.isEmpty || _emailCtrl.text.isEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists && mounted) {
          final data = doc.data();
          if (_ownerNameCtrl.text.isEmpty) {
            _ownerNameCtrl.text =
                data?['username'] ?? data?['name'] ?? user.email ?? '';
          }
          if (_emailCtrl.text.isEmpty) {
            _emailCtrl.text = user.email ?? '';
          }
          if (_phoneCtrl.text.isEmpty ||
              _waCtrl.text.isEmpty ||
              _igCtrl.text.isEmpty) {
            final contact = data?['contact'] as Map<String, dynamic>?;
            if (contact != null) {
              if (_phoneCtrl.text.isEmpty) {
                _phoneCtrl.text = contact['phone'] ?? '';
              }
              if (_waCtrl.text.isEmpty) {
                _waCtrl.text = contact['whatsapp'] ?? '';
              }
              if (_igCtrl.text.isEmpty) {
                _igCtrl.text = contact['instagram'] ?? '';
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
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
    final XFile? img = await _picker.pickImage(
      source: ImageSource.gallery,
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

  Future<String?> _uploadToCloudinary(XFile image) async {
    try {
      final bytes = await image.readAsBytes();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
      );
      request.fields['upload_preset'] = _uploadPreset;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: image.name),
      );
      final response = await request.send();
      if (response.statusCode == 200) {
        final responseData = await response.stream.toBytes();
        final jsonResponse = jsonDecode(String.fromCharCodes(responseData));
        return jsonResponse['secure_url'] as String?;
      }
      return null;
    } catch (e) {
      debugPrint('Error uploading to Cloudinary: $e');
      return null;
    }
  }

  Future<void> _removeImage(String url) async {
    setState(() {
      _imageUrls.removeWhere((img) => img == url);
      _pickedImages.removeWhere((img) => img.path == url);
    });
  }

  Future<void> _handleSubmit() async {
    // Validasi lokasi
    if (_selectedLocationCity == null || _selectedLocationCity!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pilih lokasi dari peta')));
      return;
    }

    // Validasi kontak pemilik
    if (_ownerNameCtrl.text.trim().isEmpty ||
        _emailCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _waCtrl.text.trim().isEmpty ||
        _igCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi semua data kontak pemilik')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      // Prepare update data
      final updateData = {
        'name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'species': _selectedSpecies,
        'price': _priceController.text.trim(),
        'vaccinationStatus': _selectedVaccinationStatus,
        'age': _ageController.text.trim(),
        'weight': _weightController.text.trim(),
        'description': _descriptionController.text.trim(),
        'imageUrls': _imageUrls,
        'contact': {
          'email': _emailCtrl.text.trim(),
          'phone': _phoneCtrl.text.trim(),
          'whatsapp': _waCtrl.text.trim(),
          'instagram': _igCtrl.text.trim(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add location coordinates if available
      if (_selectedLocationLatLng != null) {
        updateData['locationCoordinates'] = {
          'latitude': _selectedLocationLatLng!.latitude,
          'longitude': _selectedLocationLatLng!.longitude,
        };
      }

      await FirebaseFirestore.instance
          .collection('pets')
          .doc(widget.petId)
          .update(updateData);

      if (!mounted) return;
      setState(() => _submitting = false);

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Berhasil!'),
          content: const Text('Hewan berhasil diperbarui.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop(true);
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
    return Scaffold(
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
                // Header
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
                        "Edit Hewan",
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
                // Back Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Color(0xFF142B27),
                        ),
                        onPressed: () => Navigator.pop(context),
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
                          ? MediaQuery.of(context).size.height * 0.75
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
                      child: _buildStepContent(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    if (_step == 1) {
      return _buildStep1PetDataDanGambar();
    } else {
      return _buildStep2DataPemilik();
    }
  }

  Widget _buildStep1PetDataDanGambar() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bagian Foto Hewan
          Text(
            'Foto Hewan',
            style: bodyText.copyWith(
              color: const Color(0xFF142B27),
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _imageUrls.length + 1,
              itemBuilder: (context, index) {
                if (index == _imageUrls.length) {
                  // Add button
                  return GestureDetector(
                    onTap: _isUploading ? null : _showImageSourceDialog,
                    child: Container(
                      width: 80,
                      height: 80,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF142B27),
                          width: 2,
                        ),
                      ),
                      child: _isUploading
                          ? const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate,
                                  color: Color(0xFF142B27),
                                  size: 20,
                                ),
                                SizedBox(height: 2),
                                Text(
                                  "+ Foto",
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600,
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
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF142B27),
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.network(
                        _imageUrls[index],
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) {
                            return child;
                          }
                          return const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 10,
                      child: GestureDetector(
                        onTap: () => _removeImage(_imageUrls[index]),
                        child: Container(
                          padding: const EdgeInsets.all(2),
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
          // Bagian Data Hewan
          const SizedBox(height: 16),
          _buildTextField("Nama Pet", _nameController),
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
                        hintText: 'Pilih lokasi dari peta',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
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
                          initialLocation: _selectedLocationLatLng,
                          onLocationSelected: (latLng, cityName) {
                            setState(() {
                              _selectedLocationLatLng = latLng;
                              _selectedLocationCity = cityName;
                              _locationController.text = cityName;
                            });
                          },
                        ),
                      );
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('Peta'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2B8F7A),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  "Jenis",
                  _selectedSpecies,
                  ['Kucing', 'Anjing', 'Kelinci', 'Hamster'],
                  (v) => setState(() => _selectedSpecies = v),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTextField(
                  "Harga (Rp)",
                  _priceController,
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
            (v) => setState(() => _selectedVaccinationStatus = v),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  "Umur (bulan)",
                  _ageController,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildTextField(
                  "Berat (kg)",
                  _weightController,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildTextField("Deskripsi", _descriptionController, maxLines: 2),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: Color(0xFF142B27),
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'BATAL',
                    style: TextStyle(
                      color: Color(0xFF142B27),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF142B27),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: () {
                    // Validasi sebelum pindah ke step 2
                    if (_formKey.currentState?.validate() != true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Mohon lengkapi semua data hewan'),
                        ),
                      );
                      return;
                    }
                    if (_imageUrls.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Minimal harus ada 1 foto'),
                        ),
                      );
                      return;
                    }
                    if (_selectedSpecies == null || _selectedSpecies!.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pilih jenis hewan')),
                      );
                      return;
                    }
                    if (_selectedVaccinationStatus == null ||
                        _selectedVaccinationStatus!.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pilih status vaksinasi')),
                      );
                      return;
                    }
                    setState(() => _step = 2);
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
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep2DataPemilik() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Kontak Pemilik',
          textAlign: TextAlign.center,
          style: bodyText.copyWith(
            color: const Color(0xFF142B27),
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField("Nama Pemilik", _ownerNameCtrl),
              const SizedBox(height: 8),
              _buildTextField(
                "Email",
                _emailCtrl,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 8),
              _buildTextField(
                "No. Telepon",
                _phoneCtrl,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 8),
              _buildTextField(
                "WhatsApp",
                _waCtrl,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 8),
              _buildTextField("Instagram", _igCtrl),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 120,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF142B27), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () => setState(() => _step = 1),
                child: const Text(
                  'KEMBALI',
                  style: TextStyle(
                    color: Color(0xFF142B27),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            SizedBox(
              width: 120,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF142B27),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: _submitting ? null : _handleSubmit,
                child: _submitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'SIMPAN',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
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
            validator: (v) {
              if (v?.trim().isEmpty ?? true) {
                return 'Kolom tidak boleh kosong';
              }
              return null;
            },
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF142B27),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF142B27),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: Color(0xFF142B27),
                  width: 2,
                ),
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
    Function(String?) onChanged,
  ) {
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
              border: Border.all(color: const Color(0xFF142B27), width: 1.5),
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
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
