import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pawpal/theme/theme.dart';
import 'package:pawpal/pages/user/edit_pet_page.dart';

class PetDetailPage extends StatefulWidget {
  final String petId;
  final Map<String, dynamic> petData;
  final bool isOwner;

  const PetDetailPage({
    super.key,
    required this.petId,
    required this.petData,
    this.isOwner = true,
  });

  @override
  State<PetDetailPage> createState() => _PetDetailPageState();
}

class _PetDetailPageState extends State<PetDetailPage> {
  bool _isDeleting = false;
  bool _isAdopting = false;
  bool _isMarkingAdopted = false;
  bool _isDescriptionExpanded = false;
  late PageController _pageController;
  int _currentImageIndex = 0;
  late Map<String, dynamic> _petData;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _petData = widget.petData;
    _loadPetData();
  }

  Future<void> _loadPetData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('pets')
          .doc(widget.petId)
          .get();
      if (doc.exists && mounted) {
        setState(() {
          _petData = doc.data() as Map<String, dynamic>;
        });
      }
    } catch (e) {
      debugPrint('Error loading pet data: $e');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'approved':
        return 'Disetujui';
      case 'rejected':
        return 'Ditolak';
      case 'adopted':
        return 'Diadopsi';
      default:
        return status;
    }
  }

  Color _getStatusBadgeColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.white;
      case 'approved':
        return Colors.green.shade100;
      case 'rejected':
        return Colors.red.shade100;
      case 'adopted':
        return Colors.blue.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  Color _getStatusBadgeBorderColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.black26;
      case 'approved':
        return Colors.green.shade300;
      case 'rejected':
        return Colors.red.shade300;
      case 'adopted':
        return Colors.blue.shade300;
      default:
        return Colors.grey.shade300;
    }
  }

  Color _getStatusBadgeTextColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.black87;
      case 'approved':
        return Colors.green.shade700;
      case 'rejected':
        return Colors.red.shade700;
      case 'adopted':
        return Colors.blue.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  Future<void> _deletePet() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Hewan'),
        content: const Text('Apakah Anda yakin ingin menghapus hewan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isDeleting = true);

    try {
      await FirebaseFirestore.instance
          .collection('pets')
          .doc(widget.petId)
          .delete();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Hewan berhasil dihapus')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
  }

  Future<void> _recordAdoptionInterest() async {
    debugPrint('🔍 [CONTACT] _recordAdoptionInterest called');
    debugPrint('🔍 [CONTACT] Full _petData keys: ${_petData.keys.toList()}');
    debugPrint('🔍 [CONTACT] Full _petData: $_petData');
    final ownerId = _petData['ownerId'] as String?;
    final currentUser = FirebaseAuth.instance.currentUser;

    debugPrint('🔍 [CONTACT] Extracted ownerId: $ownerId');
    debugPrint('🔍 [CONTACT] Current user: ${currentUser?.uid}');

    if (ownerId == null || currentUser == null) {
      debugPrint('❌ [CONTACT] Missing ownerId or currentUser');
      return;
    }

    try {
      setState(() => _isAdopting = true);

      // Ambil owner data dari Firestore users collection
      debugPrint('🔍 [CONTACT] Fetching owner document for: $ownerId');
      final ownerDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .get();

      final ownerData = ownerDoc.data() ?? {};
      debugPrint('🔍 [CONTACT] Owner document exists: ${ownerDoc.exists}');
      debugPrint('🔍 [CONTACT] Owner username: ${ownerData['username']}');

      // Ambil contact dari pet data itu sendiri, bukan dari owner data
      Map<String, dynamic> contact = {};
      if (_petData['contact'] != null) {
        debugPrint(
          '🔍 [CONTACT] Contact field type in pet: ${_petData['contact'].runtimeType}',
        );
        contact = Map<String, dynamic>.from(_petData['contact'] as Map);
        debugPrint('✅ [CONTACT] Contact extracted from pet data: $contact');
      } else {
        debugPrint(
          '❌ [CONTACT] No contact field in pet data. Pet ID: ${widget.petId}',
        );
        // Fallback: Ambil dokumen pet LENGKAP langsung dari Firestore
        debugPrint('🔍 [CONTACT] Fetching FULL pet document from Firestore...');
        final petDoc = await FirebaseFirestore.instance
            .collection('pets')
            .doc(widget.petId)
            .get();

        if (petDoc.exists) {
          final petDocData = petDoc.data() ?? {};
          debugPrint(
            '🔍 [CONTACT] Full pet document keys: ${petDocData.keys.toList()}',
          );
          if (petDocData['contact'] != null) {
            contact = Map<String, dynamic>.from(petDocData['contact'] as Map);
            debugPrint(
              '✅ [CONTACT] Contact found in fresh pet document: $contact',
            );
          } else {
            debugPrint(
              '❌ [CONTACT] No contact field even in fresh pet document',
            );
          }
        }
      }

      debugPrint('📊 [CONTACT] Final contact map: $contact');

      if (!mounted) return;

      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: const Color(0xFFF5F5F5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              width: double.infinity,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF263230),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.contact_phone,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Kontak Pemilik Pet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF263230),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  // Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Container untuk semua kontak
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border(
                                left: BorderSide(
                                  color: const Color(0xFF4E7C73),
                                  width: 4,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Nama Owner
                                Text(
                                  'Nama: ${ownerData['username'] ?? ownerData['name'] ?? 'Owner'}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF263230),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Email kontak
                                if (contact['email'] != null &&
                                    (contact['email'] as String)
                                        .toString()
                                        .isNotEmpty) ...[
                                  Text(
                                    'Email: ${contact['email']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF263230),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                // Telepon
                                if (contact['phone'] != null &&
                                    (contact['phone'] as String)
                                        .toString()
                                        .isNotEmpty) ...[
                                  Text(
                                    'Telepon: ${contact['phone']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF263230),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                // WhatsApp
                                if (contact['whatsapp'] != null &&
                                    (contact['whatsapp'] as String)
                                        .toString()
                                        .isNotEmpty) ...[
                                  Text(
                                    'WhatsApp: ${contact['whatsapp']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF263230),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                // Instagram
                                if (contact['instagram'] != null &&
                                    (contact['instagram'] as String)
                                        .toString()
                                        .isNotEmpty) ...[
                                  Text(
                                    'Instagram: @${contact['instagram']}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF263230),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Info message
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF4E7C73),
                                width: 1,
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Color(0xFF4E7C73),
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Hubungi pemilik pet melalui kontak di atas untuk proses adopsi.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF263230),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Actions
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(
                            color: Color(0xFF4E7C73),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil kontak pemilik: $e')),
      );
    } finally {
      if (mounted) setState(() => _isAdopting = false);
    }
  }

  Future<void> _markAsAdopted() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Sudah Diadopsi'),
        content: const Text(
          'Apakah Anda yakin pet ini sudah diadopsi? Status tidak dapat dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Ya, Tandai Diadopsi',
              style: TextStyle(color: Colors.green),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isMarkingAdopted = true);

    try {
      await FirebaseFirestore.instance
          .collection('pets')
          .doc(widget.petId)
          .update({
            'status': 'adopted',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hewan berhasil ditandai sebagai sudah diadopsi'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isMarkingAdopted = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengubah status: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final petName = _petData['name'] ?? 'Unnamed';
    final petStatus = _petData['status'] ?? 'pending';
    final imageUrls = _petData['imageUrls'] as List<dynamic>? ?? [];
    final species = _petData['species'] ?? '-';
    final age = _petData['age'] ?? '-';
    final weight = _petData['weight'] ?? '-';
    final location = _petData['location'] ?? '-';
    final description = _petData['description'] ?? '-';
    final vaccinationStatus = _petData['vaccinationStatus'] ?? '-';
    final price = _petData['price'] ?? 0;

    final canDelete = petStatus == 'pending' && widget.isOwner;

    return Scaffold(
      backgroundColor: Colors.transparent,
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
          SafeArea(
            bottom: false,
            child: Column(
              children: [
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
                        'Detail Hewan',
                        style: headingText.copyWith(
                          fontSize: 22,
                          color: darkGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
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
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (imageUrls.isNotEmpty)
                          Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.15,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                height: 320,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(20),
                                  child: PageView.builder(
                                    controller: _pageController,
                                    onPageChanged: (index) {
                                      setState(
                                        () => _currentImageIndex = index,
                                      );
                                    },
                                    itemCount: imageUrls.length,
                                    itemBuilder: (context, index) {
                                      return Image.network(
                                        imageUrls[index],
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey.shade300,
                                                child: const Center(
                                                  child: Icon(
                                                    Icons.image_not_supported,
                                                    size: 60,
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              );
                                            },
                                      );
                                    },
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 16,
                                right: 16,
                                child: Opacity(
                                  opacity: 0.25,
                                  child: Image.asset(
                                    'assets/images/paw_bg.png',
                                    width: 70,
                                    height: 70,
                                  ),
                                ),
                              ),
                              if (imageUrls.length > 1)
                                Positioned(
                                  bottom: 12,
                                  right: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.6,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      '${_currentImageIndex + 1}/${imageUrls.length}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              if (imageUrls.length > 1)
                                Positioned(
                                  bottom: 12,
                                  left: 0,
                                  right: 0,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(
                                      imageUrls.length,
                                      (index) => Container(
                                        width: 8,
                                        height: 8,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: _currentImageIndex == index
                                              ? Colors.white
                                              : Colors.white.withValues(
                                                  alpha: 0.5,
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          )
                        else
                          Container(
                            height: 320,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                color: Colors.grey.shade300,
                                child: const Center(
                                  child: Icon(
                                    Icons.pets,
                                    size: 80,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    petName,
                                    style: headingText.copyWith(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF263230),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    formatRupiah(price),
                                    style: bodyText.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF2B8F7A),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        size: 16,
                                        color: Colors.black54,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        location,
                                        style: bodyText.copyWith(
                                          fontSize: 14,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  // Owner Profile
                                  FutureBuilder<DocumentSnapshot>(
                                    future: FirebaseFirestore.instance
                                        .collection('users')
                                        .doc(_petData['ownerId'] as String?)
                                        .get(),
                                    builder: (context, snapshot) {
                                      if (!snapshot.hasData) {
                                        return const SizedBox.shrink();
                                      }
                                      final ownerData =
                                          snapshot.data!.data()
                                              as Map<String, dynamic>?;
                                      final profileImage =
                                          ownerData?['profileImage'] as String?;
                                      final ownerName =
                                          ownerData?['username'] as String? ??
                                          'Unknown Owner';

                                      return Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundColor:
                                                Colors.grey.shade300,
                                            backgroundImage:
                                                profileImage != null &&
                                                    profileImage.isNotEmpty
                                                ? NetworkImage(profileImage)
                                                : null,
                                            child:
                                                profileImage == null ||
                                                    profileImage.isEmpty
                                                ? const Icon(
                                                    Icons.person,
                                                    size: 18,
                                                    color: Colors.white,
                                                  )
                                                : null,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              ownerName,
                                              style: bodyText.copyWith(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF263230),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusBadgeColor(petStatus),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _getStatusBadgeBorderColor(petStatus),
                                ),
                              ),
                              child: Text(
                                _getStatusText(petStatus),
                                style: bodyText.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _getStatusBadgeTextColor(petStatus),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Divider(color: Colors.grey.shade300, thickness: 1),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFA8D4CA),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildInfoChip(Icons.pets, species),
                              _buildInfoChip(
                                Icons.vaccines,
                                vaccinationStatus == 'Sudah Vaksin'
                                    ? 'Sudah Vaksin'
                                    : 'Belum Vaksin',
                              ),
                              _buildInfoChip(
                                Icons.monitor_weight_outlined,
                                '$weight Kg',
                              ),
                              _buildInfoChip(Icons.cake_outlined, '$age Bulan'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Detail',
                          style: headingText.copyWith(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF263230),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          description,
                          maxLines: _isDescriptionExpanded ? null : 3,
                          overflow: _isDescriptionExpanded
                              ? TextOverflow.visible
                              : TextOverflow.ellipsis,
                          style: bodyText.copyWith(
                            fontSize: 14,
                            color: Colors.black87,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _isDescriptionExpanded = !_isDescriptionExpanded;
                            });
                          },
                          child: Text(
                            _isDescriptionExpanded
                                ? 'Lebih Sedikit'
                                : 'Selengkapnya',
                            style: bodyText.copyWith(
                              color: const Color(0xFF263230),
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (widget.isOwner && petStatus == 'pending')
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade600,
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.2,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => EditPetPage(
                                                petId: widget.petId,
                                              ),
                                            ),
                                          ).then((value) {
                                            if (value == true && mounted) {
                                              _loadPetData();
                                            }
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(30),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 16,
                                          ),
                                          child: Center(
                                            child: Text(
                                              'Edit',
                                              style: headingText.copyWith(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF263230),
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.2,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: _isDeleting ? null : _deletePet,
                                        borderRadius: BorderRadius.circular(30),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 16,
                                          ),
                                          child: Center(
                                            child: _isDeleting
                                                ? const SizedBox(
                                                    height: 20,
                                                    width: 20,
                                                    child: CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                            Color
                                                          >(Colors.white),
                                                    ),
                                                  )
                                                : Text(
                                                    'Hapus',
                                                    style: headingText.copyWith(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        else if (canDelete)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF263230),
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _isDeleting ? null : _deletePet,
                                    borderRadius: BorderRadius.circular(30),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Center(
                                        child: _isDeleting
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              )
                                            : Text(
                                                'Delete',
                                                style: headingText.copyWith(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (!widget.isOwner && petStatus == 'approved')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E5E51),
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _isAdopting
                                        ? null
                                        : _recordAdoptionInterest,
                                    borderRadius: BorderRadius.circular(30),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Center(
                                        child: _isAdopting
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              )
                                            : Text(
                                                'Kontak Pemilik',
                                                style: headingText.copyWith(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (widget.isOwner && petStatus == 'approved')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E5E51),
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _isMarkingAdopted
                                        ? null
                                        : _markAsAdopted,
                                    borderRadius: BorderRadius.circular(30),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Center(
                                        child: _isMarkingAdopted
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(Colors.white),
                                                ),
                                              )
                                            : Text(
                                                'Tandai Sudah Diadopsi',
                                                style: headingText.copyWith(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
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

  Widget _buildInfoChip(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.black87, size: 24),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: bodyText.copyWith(
            fontSize: 12,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
