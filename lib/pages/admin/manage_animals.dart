import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pawpal/theme/theme.dart';

class ManageAnimalsPage extends StatefulWidget {
  const ManageAnimalsPage({super.key});

  @override
  State<ManageAnimalsPage> createState() => _ManageAnimalsPageState();
}

class _ManageAnimalsPageState extends State<ManageAnimalsPage> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  Stream<QuerySnapshot<Map<String, dynamic>>> _petStream() {
    return FirebaseFirestore.instance
        .collection('pets')
        .where('status', whereIn: ['approved', 'adopted'])
        .snapshots(includeMetadataChanges: true);
  }

  Future<void> _deletePet(String petId) async {
    try {
      await FirebaseFirestore.instance.collection('pets').doc(petId).delete();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Hewan berhasil dihapus')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus hewan: $e')));
      }
    }
  }

  void _showDeleteDialog(String petId, String petName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Hewan'),
        content: Text('Apakah Anda yakin ingin menghapus "$petName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deletePet(petId);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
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
          ...[
            Positioned(
              top: 90,
              right: 24,
              child: Opacity(
                opacity: 0.24,
                child: Image.asset('assets/images/paw_bg.png', width: 70),
              ),
            ),
            Positioned(
              top: 30,
              right: 80,
              child: Opacity(
                opacity: 0.18,
                child: Image.asset('assets/images/paw_bg.png', width: 40),
              ),
            ),
          ],
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cari Berdasarkan Nama',
                        style: bodyText.copyWith(
                          color: darkGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: searchController,
                        onChanged: (v) => setState(
                          () => searchQuery = v.trim().toLowerCase(),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Cari hewan...',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.grey,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Masukkan nama hewan yang ingin dicari',
                        style: bodyText.copyWith(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Kelola Hewan',
                        style: headingText.copyWith(
                          fontSize: 16,
                          color: darkGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _petStream(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 80,
                                color: Colors.red.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Error: ${snapshot.error}',
                                style: bodyText.copyWith(
                                  color: Colors.red.shade600,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        );
                      }

                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.pets_outlined,
                                size: 80,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Tidak ada hewan',
                                style: bodyText.copyWith(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final docs = snapshot.data!.docs.where((doc) {
                        if (searchQuery.isEmpty) return true;
                        final name = (doc.data()['name'] ?? '')
                            .toString()
                            .toLowerCase();
                        return name.contains(searchQuery);
                      }).toList();

                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            'Tidak ditemukan',
                            style: bodyText.copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        );
                      }

                      return GridView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.0,
                            ),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final data = docs[index].data();
                          final petId = docs[index].id;
                          final petName =
                              data['name']?.toString() ?? 'hewan ini';
                          return _PetCard(
                            data: data,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => _ManagePetDetail(
                                    petId: petId,
                                    data: data,
                                  ),
                                ),
                              );
                            },
                            onDelete: () => _showDeleteDialog(petId, petName),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildAdminNavBar(),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFFB9E3DB),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                'Kelola Hewan',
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
                    Navigator.pushReplacementNamed(context, '/admin_dashboard');
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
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
          _navItem(icon: Icons.pets, active: true, onTap: () {}),
          _navItem(
            icon: Icons.person_outline,
            active: false,
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/admin_profile'),
          ),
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

class _PetCard extends StatelessWidget {
  const _PetCard({
    required this.data,
    required this.onTap,
    required this.onDelete,
  });

  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUrl = data['imageUrl'] as String?;
    final name = data['name']?.toString() ?? 'Tanpa Nama';
    final uploader =
        data['uploadedBy']?.toString() ??
        data['ownerName']?.toString() ??
        data['contact']?['email']?.toString() ??
        'Tidak Diketahui';
    final price = data['price']?.toString() ?? '0';
    final status = data['status']?.toString() ?? 'pending';

    // Warna dan teks status
    Color statusColor;
    String statusText;
    switch (status.toLowerCase()) {
      case 'approved':
        statusColor = Colors.green;
        statusText = 'Disetujui';
        break;
      case 'pending':
        statusColor = Colors.orange;
        statusText = 'Menunggu';
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusText = 'Ditolak';
        break;
      case 'adopted':
        statusColor = Colors.blue;
        statusText = 'Diadopsi';
        break;
      default:
        statusColor = Colors.grey;
        statusText = status;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFE8F3EF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  child: imageUrl != null && imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          height: 110,
                          width: double.infinity,
                          color: Colors.grey.shade300,
                          child: const Icon(
                            Icons.pets,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                ),
                // Badge status
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: headingText.copyWith(
                    fontSize: 13,
                    color: darkGreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 2),
                child: Text(
                  uploader,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodyText.copyWith(
                    fontSize: 11,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: Text(
                  formatRupiah(price),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: bodyText.copyWith(
                    fontSize: 12,
                    color: const Color(0xFF142B27),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManagePetDetail extends StatefulWidget {
  const _ManagePetDetail({required this.petId, required this.data});

  final String petId;
  final Map<String, dynamic> data;

  @override
  State<_ManagePetDetail> createState() => _ManagePetDetailState();
}

class _ManagePetDetailState extends State<_ManagePetDetail> {
  late String status;
  bool showFullDesc = false;
  int currentImageIndex = 0;
  late PageController _pageController;
  bool _isDescriptionExpanded = false;

  @override
  void initState() {
    super.initState();
    status = (widget.data['status'] ?? 'pending').toString();
    _pageController = PageController();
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
      builder: (_) => AlertDialog(
        title: const Text('Hapus Hewan'),
        content: const Text('Apakah Anda yakin ingin menghapus hewan ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection('pets')
            .doc(widget.petId)
            .delete();
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Hewan berhasil dihapus')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final imageUrls = data['imageUrls'] as List<dynamic>? ?? [];
    final name = data['name']?.toString() ?? 'Tanpa Nama';
    final location = data['location']?.toString() ?? '—';
    final species = data['species']?.toString() ?? 'Tidak Diketahui';
    final vaccinationStatus =
        data['vaccinationStatus']?.toString() ?? 'Belum Vaksin';
    final weight = data['weight']?.toString() ?? '-';
    final age = data['age']?.toString() ?? '-';
    final desc = data['description']?.toString() ?? 'Tidak ada deskripsi';
    final price = data['price'] ?? 0;
    final petStatus = data['status'] ?? 'approved';

    return Scaffold(
      backgroundColor: const Color(0xFFB9E3DB),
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
              mainAxisSize: MainAxisSize.max,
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
                        Stack(
                          children: [
                            Container(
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
                              height: 320,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: imageUrls.isNotEmpty
                                    ? PageView.builder(
                                        controller: _pageController,
                                        onPageChanged: (index) {
                                          setState(
                                            () => currentImageIndex = index,
                                          );
                                        },
                                        itemCount: imageUrls.length,
                                        itemBuilder: (context, index) {
                                          return Image.network(
                                            imageUrls[index].toString(),
                                            width: double.infinity,
                                            height: 320,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Container(
                                                    height: 320,
                                                    color: Colors.grey.shade300,
                                                    child: const Center(
                                                      child: Icon(
                                                        Icons
                                                            .image_not_supported,
                                                        size: 50,
                                                        color: Colors.grey,
                                                      ),
                                                    ),
                                                  );
                                                },
                                          );
                                        },
                                      )
                                    : Container(
                                        height: 320,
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
                                        color: currentImageIndex == index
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
                                    name,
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
                                      Expanded(
                                        child: Text(
                                          location,
                                          style: bodyText.copyWith(
                                            fontSize: 14,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  FutureBuilder<DocumentSnapshot>(
                                    future: FirebaseFirestore.instance
                                        .collection('users')
                                        .doc(data['ownerId'] as String?)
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
                              _infoChipVertical(Icons.pets, species),
                              _infoChipVertical(
                                Icons.vaccines,
                                vaccinationStatus == 'Sudah Vaksin'
                                    ? 'Sudah Vaksin'
                                    : 'Belum Vaksin',
                              ),
                              _infoChipVertical(
                                Icons.monitor_weight_outlined,
                                '$weight Kg',
                              ),
                              _infoChipVertical(
                                Icons.cake_outlined,
                                '$age Bulan',
                              ),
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
                          desc,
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
                                    color: Colors.black.withValues(alpha: 0.2),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _deletePet,
                                  borderRadius: BorderRadius.circular(30),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Hapus',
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
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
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
          GestureDetector(
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/admin_dashboard'),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.home, size: 26, color: Colors.black),
            ),
          ),
          GestureDetector(
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/verify_page'),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline,
                size: 26,
                color: Colors.black,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Color(0xFF263230),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pets, size: 26, color: Colors.white),
            ),
          ),
          GestureDetector(
            onTap: () =>
                Navigator.pushReplacementNamed(context, '/admin_profile'),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.person_outline,
                size: 26,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoChipVertical(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 24, color: const Color(0xFF263230)),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: bodyText.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
