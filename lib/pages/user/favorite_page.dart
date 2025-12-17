import 'package:flutter/material.dart';
import 'package:pawpal/theme/theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pawpal/pages/user/pet_detail_page.dart';

class FavoritePage extends StatefulWidget {
  final List<Map<String, dynamic>> pets;
  final Function(Map<String, dynamic> pet)? onToggleFavorite;
  final VoidCallback? onBack;

  const FavoritePage({
    super.key,
    required this.pets,
    this.onToggleFavorite,
    this.onBack,
  });

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  void toggleFavorite(String petId, bool currentStatus) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid);

    try {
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
    final content = Stack(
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

        // 🐾 Paw background pattern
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

        // 🐶 Konten utama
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
                      "Hewan Favorit",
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
                      onPressed: widget.onBack ?? () {},
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Label Hewan Favorit
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  "Hewan Favorit",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF142B27),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // 🐕 Grid hewan favorit
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildFavoriteGrid(),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: content,
    );
  }

  Widget _buildFavoriteGrid() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return Center(
        child: Text(
          "Silakan login untuk melihat favorit.",
          style: bodyText.copyWith(color: Colors.black54, fontSize: 16),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF4E7C73)),
          );
        }

        List<dynamic> favoritePetIds = [];
        if (userSnapshot.hasData && userSnapshot.data != null) {
          final data = userSnapshot.data!.data() as Map<String, dynamic>?;
          favoritePetIds = (data?['favoritePets'] as List<dynamic>?) ?? [];
        }

        if (favoritePetIds.isEmpty) {
          return SizedBox(
            height: 300,
            child: Center(
              child: Text(
                "Belum ada pet favorit.",
                style: bodyText.copyWith(color: Colors.black54, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        // Firebase whereIn memiliki batas 10 item, jadi kita perlu menanganinya
        final List<String> petIdsToQuery = favoritePetIds
            .cast<String>()
            .take(10)
            .toList();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('pets')
              .where(FieldPath.documentId, whereIn: petIdsToQuery)
              .snapshots(),
          builder: (context, petSnapshot) {
            if (petSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF4E7C73)),
              );
            }

            if (!petSnapshot.hasData || petSnapshot.data!.docs.isEmpty) {
              return SizedBox(
                height: 300,
                child: Center(
                  child: Text(
                    "Belum ada pet favorit.",
                    style: bodyText.copyWith(
                      color: Colors.black54,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final pets = petSnapshot.data!.docs;

            return GridView.builder(
              padding: const EdgeInsets.only(bottom: 100, top: 8),
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: pets.length,
              itemBuilder: (context, index) {
                final doc = pets[index];
                final petData = doc.data() as Map<String, dynamic>;
                petData['id'] = doc.id;
                petData['liked'] = true; // Selalu true di favorit

                return FavPetCard(
                  pet: petData,
                  onLikeToggled: () => toggleFavorite(doc.id, true),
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

// ================= 🐾 PET CARD =================
class FavPetCard extends StatelessWidget {
  final Map<String, dynamic> pet;
  final VoidCallback onLikeToggled;
  final VoidCallback? onTap;

  const FavPetCard({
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
            // 🐶 Gambar
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: Builder(
                  builder: (_) {
                    final imageUrls = pet['imageUrls'] as List<dynamic>?;
                    final firstImage =
                        (imageUrls != null && imageUrls.isNotEmpty)
                        ? imageUrls[0].toString()
                        : '';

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
                    }
                    return Container(
                      color: Colors.grey.shade300,
                      child: const Center(
                        child: Icon(Icons.pets, size: 48, color: Colors.grey),
                      ),
                    );
                  },
                ),
              ),
            ),

            // 🏷️ Detail + tombol like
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            pet['name'] ?? 'Tanpa Nama',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatRupiah(pet['price']),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 22,
                      icon: const Icon(Icons.favorite, color: Colors.redAccent),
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
