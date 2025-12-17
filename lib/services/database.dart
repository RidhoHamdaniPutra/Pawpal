import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final _db = FirebaseFirestore.instance;

  // Contoh: ambil daftar hewan sebagai Map
  Stream<List<Map<String, dynamic>>> streamAnimals() {
    return _db
        .collection('animals')
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  Future<Map<String, dynamic>?> getAnimalById(String id) async {
    final doc = await _db.collection('animals').doc(id).get();
    return doc.exists ? doc.data() : null;
  }

  Future<void> addAnimal(Map<String, dynamic> data) {
    return _db.collection('animals').add(data);
  }

  Future<void> updateAnimal(String id, Map<String, dynamic> data) {
    return _db.collection('animals').doc(id).update(data);
  }

  Future<void> deleteAnimal(String id) {
    return _db.collection('animals').doc(id).delete();
  }
}
