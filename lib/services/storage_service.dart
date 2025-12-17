import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final _storage = FirebaseStorage.instance;

  // Fungsi untuk upload gambar dan mengembalikan URL download
  Future<String> uploadAnimalImage(String pathLocal, String filename) async {
    final ref = _storage.ref().child('animals/$filename');
    final task = await ref.putFile(Uri.file(pathLocal).toFilePath() as dynamic);
    return await task.ref.getDownloadURL();
  }
}
