import 'dart:convert';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  final FirebaseStorage _storage = FirebaseStorage.instance;
  final _uuid = const Uuid();

  /// Uploads an image [XFile] to Firebase Storage under `item_images/`
  /// and returns the download URL.
  /// Falls back to a Base64 data URI if Firebase Storage is unavailable/unbilled.
  Future<String> uploadItemImage(XFile file) async {
    final fileName = '${_uuid.v4()}_${file.name}';

    try {
      final ref = _storage.ref().child('item_images/$fileName');
      UploadTask uploadTask;

      final bytes = await file.readAsBytes();
      final metadata = SettableMetadata(contentType: 'image/jpeg');
      uploadTask = ref.putData(bytes, metadata);

      // 4-second timeout: if Firebase Storage hangs/retries indefinitely due to CORS or unbilled storage, fallback to Base64 instantly
      final snapshot = await uploadTask.timeout(const Duration(seconds: 4));
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      debugPrint('====================================================');
      debugPrint('[StorageService Info] Firebase Storage upload timed out / unbilled ($e).');
      debugPrint('Using instant Base64 image encoding fallback!');
      debugPrint('====================================================');
      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);
      return 'data:image/jpeg;base64,$base64String';
    }
  }
}

