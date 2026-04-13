import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final storageServiceProvider = Provider<StorageService>((ref) => StorageService());

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadFile(File file, String path) async {
    final ref = _storage.ref(path);
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<String> uploadThumbnail(File file, String courseId) async {
    return uploadFile(file, 'course_thumbnails/$courseId/${DateTime.now().millisecondsSinceEpoch}.jpg');
  }

  Future<String> uploadPDF(File file, String courseId, String lessonId) async {
    return uploadFile(file, 'course_pdfs/$courseId/$lessonId.pdf');
  }

  Future<void> deleteFile(String url) async {
    await _storage.refFromURL(url).delete();
  }
}
