import 'package:flutter/material.dart';

// tambahkan definisi bila belum ada
const Color kPrimaryColor = Color(0xFF6C63FF);

// 🎨 Palet warna PawPal (berdasarkan desain figma)
Color black = const Color(0xFF000000);
Color darkGreen = const Color(0xFF142B27);
Color grayLight = const Color(0xFFD9D9D9);
Color white = const Color(0xFFFFFFFF);
Color mint = const Color(0xFFD8F3DC);
Color greenSoft = const Color(0xFF89BCB3);
Color greenGray = const Color(0xFF96B3AE);
Color darkGray = const Color(0xFF3F3F3F);
Color warningLight = const Color(0xFFB9E3DB);

// 🖋️ Gaya teks utama dengan Anonymous Pro & Roboto
TextStyle headingText = const TextStyle(
  fontFamily: 'AnonymousPro', // font judul
  fontSize: 28,
  fontWeight: FontWeight.bold,
  color: Colors.black,
);

TextStyle bodyText = const TextStyle(
  fontFamily: 'Roboto', // font isi teks
  fontSize: 14,
  fontWeight: FontWeight.w400,
  color: Colors.black87,
);

TextStyle buttonText = const TextStyle(
  fontFamily: 'Roboto',
  fontSize: 16,
  fontWeight: FontWeight.w600,
  color: Colors.white,
);

// 💰 Helper function untuk format Rupiah
String formatRupiah(dynamic price) {
  if (price == null) return 'Rp 0';

  // Convert to string if not already
  String priceStr = price.toString().replaceAll(RegExp(r'[^0-9]'), '');

  if (priceStr.isEmpty) return 'Rp 0';

  int priceInt = int.tryParse(priceStr) ?? 0;

  // Format dengan pemisah ribuan
  String formatted = priceInt.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );

  return 'Rp $formatted';
}
