import 'dart:typed_data';

import 'package:event_organizer/core/storage/storage_repository.dart';

/// Хмарне сховище для тестів: не звертається до мережі.
class FakeStorageRepository implements StorageRepository {
  /// Якщо задано — наступне завантаження завершиться цією помилкою.
  StorageException? nextFailure;

  /// Журнал завантажень: «папка/ім'я файлу».
  final List<String> uploads = [];

  @override
  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  }) async {
    final failure = nextFailure;
    if (failure != null) {
      nextFailure = null;
      throw failure;
    }
    uploads.add('$folder/$fileName');
    return 'https://storage.test/$folder/$fileName';
  }
}
