import 'dart:typed_data';

/// Контракт хмарного сховища файлів (завдання 8 Лаби 6).
///
/// Екрани й [UploadCubit] працюють лише з цим інтерфейсом. Поточна
/// реалізація — `SupabaseStorageRepository`; у тестах підставляється фейк.
abstract interface class StorageRepository {
  /// Завантажує зображення в папку [folder] і повертає публічне
  /// HTTPS-посилання на нього. У разі помилки кидає [StorageException].
  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  });
}

/// Помилка хмарного сховища (текст українською для користувача).
class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => 'StorageException($message)';
}

/// Обмеження на файли зображень, що завантажуються у сховище.
abstract final class ImageRules {
  /// Найбільший дозволений розмір файлу — 5 МБ.
  static const int maxBytes = 5 * 1024 * 1024;

  /// Розширення → MIME-тип.
  static const Map<String, String> mimeTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
  };

  /// Розширення файлу в нижньому регістрі (порожнє, якщо його немає).
  static String extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot == -1 || dot == fileName.length - 1) return '';
    return fileName.substring(dot + 1).toLowerCase();
  }

  /// Текст помилки або null, якщо файл підходить.
  static String? validate({required String fileName, required int size}) {
    if (!mimeTypes.containsKey(extensionOf(fileName))) {
      return 'Оберіть зображення у форматі JPG, PNG, WebP або GIF';
    }
    if (size == 0) return 'Файл порожній';
    if (size > maxBytes) return 'Файл завеликий. Максимум 5 МБ';
    return null;
  }
}
