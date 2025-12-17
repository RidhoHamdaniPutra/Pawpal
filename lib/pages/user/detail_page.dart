import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pawpal/theme/theme.dart';

class DetailPage extends StatelessWidget {
  final String petId;
  const DetailPage({super.key, required this.petId});

  @override
  Widget build(BuildContext context) {
    final docRef = FirebaseFirestore.instance.collection('pets').doc(petId);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: FutureBuilder<DocumentSnapshot>(
        future: docRef.get(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SafeArea(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xFF4E7C73)),
              ),
            );
          }
          if (!snap.hasData || !snap.data!.exists) {
            return SafeArea(
              child: Center(
                child: Text(
                  'Pet not found',
                  style: TextStyle(color: Colors.black),
                ),
              ),
            );
          }

          final data = snap.data!.data() as Map<String, dynamic>;
          final name = data['name'] ?? 'Unknown';
          final location = data['location'] ?? '-';
          final status = (data['status'] ?? true)
              ? 'Tersedia'
              : 'Tidak tersedia';
          final species = data['species'] ?? '';
          final price = data['price'] ?? '';
          final age = data['age']?.toString() ?? '-';
          final description = data['description'] ?? data['details'] ?? '-';
          final imageUrl = data['imageUrl'] ?? '';
          final contact = (data['contact'] is Map)
              ? Map<String, dynamic>.from(data['contact'])
              : <String, dynamic>{};

          final ownerEmail = contact['email'] ?? '';
          final ownerPhone = contact['phone'] ?? '';
          final ownerWhatsapp = contact['whatsapp'] ?? '';
          final ownerInstagram = contact['instagram'] ?? '';

          return Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFFFFFFF), Color(0xFFB9E3DB)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    // Gambar & kontrol atas
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            SizedBox(
                              height: 260,
                              width: double.infinity,
                              child: imageUrl.toString().isNotEmpty
                                  ? (imageUrl.toString().startsWith('http')
                                        ? Image.network(
                                            imageUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Image.asset(
                                                  'assets/images/default_profile.png',
                                                  fit: BoxFit.cover,
                                                ),
                                          )
                                        : Image.asset(
                                            imageUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Image.asset(
                                                  'assets/images/default_profile.png',
                                                  fit: BoxFit.cover,
                                                ),
                                          ))
                                  : Image.asset(
                                      'assets/images/default_profile.png',
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            Positioned(
                              left: 8,
                              top: 8,
                              child: CircleAvatar(
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.8,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_back),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: CircleAvatar(
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.8,
                                ),
                                child: const Icon(
                                  Icons.pets,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Info & details
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on,
                                            size: 14,
                                            color: Colors.black54,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            location,
                                            style: const TextStyle(
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: (status == 'Tersedia')
                                              ? const Color(0xFF2B8F7A)
                                              : Colors.grey,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          status,
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        formatRupiah(price),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // Baris atribut dasar
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    Column(
                                      children: [
                                        const Icon(
                                          Icons.pets,
                                          color: Colors.black54,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          species,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        const Icon(
                                          Icons.calendar_today,
                                          color: Colors.black54,
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          age,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        const Icon(
                                          Icons.info_outline,
                                          color: Colors.black54,
                                        ),
                                        const SizedBox(height: 6),
                                        const Text(
                                          'Condition',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              const Text(
                                'Description',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                description,
                                style: const TextStyle(color: Colors.black87),
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                'Contact Owner',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Contact list (tampil saja, tanpa launching)
                              Card(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    ListTile(
                                      leading: const Icon(Icons.email),
                                      title: Text(
                                        ownerEmail.isNotEmpty
                                            ? ownerEmail
                                            : '-',
                                      ),
                                      subtitle: const Text('Surel'),
                                    ),
                                    const Divider(height: 1),
                                    ListTile(
                                      leading: const Icon(Icons.phone),
                                      title: Text(
                                        ownerPhone.isNotEmpty
                                            ? ownerPhone
                                            : '-',
                                      ),
                                      subtitle: const Text('Telepon'),
                                    ),
                                    const Divider(height: 1),
                                    ListTile(
                                      leading: const Icon(Icons.message),
                                      title: Text(
                                        ownerWhatsapp.isNotEmpty
                                            ? ownerWhatsapp
                                            : '-',
                                      ),
                                      subtitle: const Text('WhatsApp'),
                                    ),
                                    const Divider(height: 1),
                                    ListTile(
                                      leading: const Icon(Icons.camera_alt),
                                      title: Text(
                                        ownerInstagram.isNotEmpty
                                            ? ownerInstagram
                                            : '-',
                                      ),
                                      subtitle: const Text('Instagram'),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
