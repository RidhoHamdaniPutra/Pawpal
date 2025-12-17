import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pawpal/pages/user/favorite_page.dart';
import 'package:pawpal/pages/user/my_uploads_page.dart';
import 'package:pawpal/pages/user/profile_page.dart';
import 'package:pawpal/theme/theme.dart';
import 'package:pawpal/widgets/bottom_navbar.dart';
import 'package:pawpal/pages/user/pet_detail_page.dart';
import 'package:pawpal/services/location_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  bool isLoading = false;
  bool filterByLocation = false;
  String? userCity;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showSearchBar = false;

  final List<String> categories = [
    'Semua',
    'Kucing',
    'Anjing',
    'Kelinci',
    'Hamster',
    'Burung',
  ];
  String selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void toggleFavorite(String petId, bool currentStatus) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid);

    try {
      // Simpan favorite di user document, bukan di pet document
      if (currentStatus) {
        // Hapus dari favorit
        await userDoc.update({
          'favoritePets': FieldValue.arrayRemove([petId]),
        });
      } else {
        // Tambahkan ke favorit
        await userDoc.update({
          'favoritePets': FieldValue.arrayUnion([petId]),
        });
      }
    } catch (e) {
      debugPrint('Error updating favorite: $e');
      // Jika error (misalnya field belum ada), buat field baru
      try {
        await userDoc.set({
          'favoritePets': [petId],
        }, SetOptions(merge: true));
      } catch (e2) {
        debugPrint('Error creating favorite field: $e2');
      }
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
          // 🌿 Background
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

          // 🐾 Background paw prints
          Positioned(
            top: 20,
            right: 20,
            child: Transform.rotate(
              angle: -0.3,
              child: Opacity(
                opacity: 0.20,
                child: Image.asset('assets/images/paw_bg.png', width: 100),
              ),
            ),
          ),
          Positioned(
            top: 90,
            right: 80,
            child: Transform.rotate(
              angle: 0.2,
              child: Opacity(
                opacity: 0.12,
                child: Image.asset('assets/images/paw_bg.png', width: 60),
              ),
            ),
          ),

          // 🐶 Konten utama
          Builder(
            builder: (context) {
              if (selectedIndex == 0) {
                return SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: buildHomeContent(),
                  ),
                );
              } else if (selectedIndex == 1) {
                return FavoritePage(
                  pets: [],
                  onToggleFavorite: null,
                  onBack: () {
                    setState(() => selectedIndex = 0);
                  },
                );
              } else if (selectedIndex == 2) {
                return MyUploadsPage(
                  onBack: () {
                    setState(() => selectedIndex = 0);
                  },
                );
              } else {
                return ProfilePage(
                  onBack: () {
                    setState(() => selectedIndex = 0);
                  },
                );
              }
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomNavbar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() => selectedIndex = index);
        },
      ),
    );
  }

  Widget buildHomeContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildHeader(),
        if (_showSearchBar)
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              onSubmitted: (value) {
                setState(() {
                  _searchQuery = value;
                  _showSearchBar = false;
                });
                FocusScope.of(context).unfocus();
              },
              decoration: InputDecoration(
                hintText: 'Cari hewan tersedia',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                            _showSearchBar = false;
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        // Kategori hewan
        const Text(
          "Kategori",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF142B27),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(height: 90, child: buildCategories()),
        const SizedBox(height: 12),
        // Bagian filter lokasi
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Hewan Tersedia",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF142B27),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final location = filterByLocation == false;
                if (location) {
                  try {
                    final position = await LocationService.getCurrentLocation();
                    if (position == null) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tidak dapat mengakses lokasi'),
                          ),
                        );
                      }
                      return;
                    }
                    final city = await LocationService.getCityNameFromPosition(
                      position,
                    );
                    setState(() {
                      filterByLocation = true;
                      userCity = city;
                    });
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal mendapat lokasi: $e')),
                      );
                    }
                  }
                } else {
                  setState(() {
                    filterByLocation = false;
                    userCity = null;
                  });
                }
              },
              icon: Icon(
                filterByLocation ? Icons.location_on : Icons.location_off,
              ),
              label: const Text('Lokasi Saat Ini'),
              style: ElevatedButton.styleFrom(
                backgroundColor: filterByLocation
                    ? const Color(0xFF2B8F7A)
                    : Colors.grey[400],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: buildPetGrid(),
          ),
        ),
      ],
    );
  }

  Widget buildHeader() {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;

    if (uid == null) {
      // Jika belum login
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundImage: AssetImage(
                  'assets/images/default_profile.png',
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Hallo!!", style: bodyText),
                  Text('Pengguna', style: headingText.copyWith(fontSize: 17)),
                ],
              ),
            ],
          ),
          IconButton(
            icon: Icon(_showSearchBar ? Icons.close : Icons.search, size: 28),
            onPressed: () {
              setState(() {
                _showSearchBar = !_showSearchBar;
                if (!_showSearchBar) {
                  _searchQuery = '';
                  _searchController.clear();
                }
              });
            },
          ),
        ],
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, snapshot) {
        String displayName = '';
        if (snapshot.connectionState == ConnectionState.waiting) {
          // Tampilkan loading kecil di tempat nama
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundImage: const AssetImage(
                      'assets/images/default_profile.png',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Hallo!!", style: bodyText),
                      const SizedBox(height: 4),
                      const SizedBox(
                        height: 16,
                        width: 60,
                        child: LinearProgressIndicator(
                          color: Color(0xFF4E7C73),
                          backgroundColor: Colors.black12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                icon: Icon(
                  _showSearchBar ? Icons.close : Icons.search,
                  size: 28,
                ),
                onPressed: () {
                  setState(() {
                    _showSearchBar = !_showSearchBar;
                    if (!_showSearchBar) {
                      _searchQuery = '';
                      _searchController.clear();
                    }
                  });
                },
              ),
            ],
          );
        }
        String? profileImageUrl;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          displayName = (data?['username'] ?? '').toString();
          profileImageUrl = data?['profileImage'] as String?;
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundImage:
                      profileImageUrl != null && profileImageUrl.isNotEmpty
                      ? NetworkImage(profileImageUrl) as ImageProvider
                      : const AssetImage('assets/images/default_profile.png'),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Hallo!!", style: bodyText),
                    Text(
                      displayName.isNotEmpty ? displayName : 'User',
                      style: headingText.copyWith(fontSize: 17),
                    ),
                  ],
                ),
              ],
            ),
            IconButton(
              icon: Icon(_showSearchBar ? Icons.close : Icons.search, size: 28),
              onPressed: () {
                setState(() {
                  _showSearchBar = !_showSearchBar;
                  if (!_showSearchBar) {
                    _searchQuery = '';
                    _searchController.clear();
                  }
                });
              },
            ),
          ],
        );
      },
    );
  }

  Widget buildCategories() {
    final Map<String, String> emoji = {
      'Semua': '🐾',
      'Kucing': '🐱',
      'Anjing': '🐶',
      'Kelinci': '🐰',
      'Hamster': '🐹',
      'Burung': '🐦',
    };
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: categories.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        final c = categories[i];
        final selected = c == selectedCategory;
        return GestureDetector(
          onTap: () => setState(() => selectedCategory = c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 90,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? greenSoft : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: darkGreen),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(emoji[c] ?? '', style: const TextStyle(fontSize: 26)),
                const SizedBox(height: 6),
                Text(
                  c,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.black,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildPetGrid() {
    // hanya tampilkan hewan yang disetujui admin
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('pets')
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, petSnapshot) {
        if (petSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4E7C73)),
          );
        }
        if (!petSnapshot.hasData || petSnapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Belum ada hewan tersedia.'));
        }

        // Baca favorite pets dari user document
        final currentUser = FirebaseAuth.instance.currentUser;
        return StreamBuilder<DocumentSnapshot>(
          stream: currentUser != null
              ? FirebaseFirestore.instance
                    .collection('users')
                    .doc(currentUser.uid)
                    .snapshots()
              : Stream.empty(),
          builder: (context, userSnapshot) {
            List<dynamic> favoritePets = [];
            if (userSnapshot.hasData && userSnapshot.data != null) {
              final data = userSnapshot.data!.data() as Map<String, dynamic>?;
              favoritePets = (data?['favoritePets'] as List<dynamic>?) ?? [];
            }
            final favoritePetIds = favoritePets.cast<String>().toSet();

            final docs = petSnapshot.data!.docs;
            // Terapkan filter kategori jika bukan 'Semua'
            var filteredDocs = selectedCategory.toLowerCase() == 'semua'
                ? docs
                : docs.where((d) {
                    final m = d.data() as Map<String, dynamic>;
                    final type = (m['type'] ?? '').toString().toLowerCase();
                    final species = (m['species'] ?? '')
                        .toString()
                        .toLowerCase();
                    final category = selectedCategory.toLowerCase();

                    // Pemetaan kategori ke tipe/species yang mungkin
                    final categoryMap = {
                      'kucing': ['cats', 'cat', 'kucing'],
                      'anjing': ['dogs', 'dog', 'anjing'],
                      'kelinci': ['rabbits', 'rabbit', 'kelinci'],
                      'hamster': ['hamsters', 'hamster', 'hamster'],
                      'burung': ['birds', 'bird', 'burung'],
                    };

                    final validValues = categoryMap[category] ?? [category];
                    return validValues.contains(type) ||
                        validValues.contains(species);
                  }).toList();

            // Terapkan filter lokasi jika diaktifkan
            if (filterByLocation && userCity != null) {
              filteredDocs = filteredDocs.where((d) {
                final m = d.data() as Map<String, dynamic>;
                final petLocation = (m['location'] ?? '').toString();
                return petLocation.toLowerCase().contains(
                  userCity!.toLowerCase(),
                );
              }).toList();
            }

            // Terapkan filter search jika ada query
            if (_searchQuery.isNotEmpty) {
              filteredDocs = filteredDocs.where((d) {
                final m = d.data() as Map<String, dynamic>;
                final name = (m['name'] ?? '').toString().toLowerCase();
                final species = (m['species'] ?? '').toString().toLowerCase();
                final type = (m['type'] ?? '').toString().toLowerCase();
                final query = _searchQuery.toLowerCase();
                return name.contains(query) ||
                    species.contains(query) ||
                    type.contains(query);
              }).toList();
            }

            return GridView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 100),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: filteredDocs.length,
              itemBuilder: (context, i) {
                final doc = filteredDocs[i];
                final petData = (doc.data() as Map<String, dynamic>)
                  ..['id'] = doc.id
                  ..['liked'] = favoritePetIds.contains(doc.id);
                final isLiked = favoritePetIds.contains(doc.id);
                return PetCard(
                  pet: petData,
                  onLikeToggled: () => toggleFavorite(doc.id, isLiked),
                  onTap: () {
                    final currentUser = FirebaseAuth.instance.currentUser;
                    final ownerId = petData['ownerId'] as String?;
                    final isOwner =
                        currentUser != null && ownerId == currentUser.uid;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PetDetailPage(
                          petId: doc.id,
                          petData: petData,
                          isOwner: isOwner,
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class PetCard extends StatelessWidget {
  final Map<String, dynamic> pet;
  final VoidCallback onLikeToggled;
  final VoidCallback? onTap;
  const PetCard({
    super.key,
    required this.pet,
    required this.onLikeToggled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Builder(
                  builder: (_) {
                    final imageUrls = pet['imageUrls'] as List<dynamic>?;
                    debugPrint(
                      '🖼️ Pet ${pet['name']}: imageUrls = $imageUrls',
                    );
                    final firstImage =
                        (imageUrls != null && imageUrls.isNotEmpty)
                        ? imageUrls[0].toString()
                        : '';
                    debugPrint('🖼️ First image: $firstImage');

                    if (firstImage.isNotEmpty &&
                        firstImage.startsWith('http')) {
                      return Image.network(
                        firstImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade300,
                          child: const Center(
                            child: Icon(
                              Icons.pets,
                              size: 48,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      );
                    } else {
                      return Container(
                        color: Colors.grey.shade300,
                        child: const Center(
                          child: Icon(Icons.pets, size: 48, color: Colors.grey),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          pet['name'] ?? 'Tanpa Nama',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          formatRupiah(pet['price']),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(
                        pet['liked'] == true
                            ? Icons.favorite
                            : Icons.favorite_border_outlined,
                        color: pet['liked'] == true
                            ? Colors.redAccent
                            : Colors.grey,
                      ),
                      onPressed: onLikeToggled,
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
