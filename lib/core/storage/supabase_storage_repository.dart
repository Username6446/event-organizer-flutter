import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'storage_repository.dart';

/// Хмарне сховище файлів на основі Supabase Storage (REST API).
///
/// Файли потрапляють у bucket [bucket] за запитом
/// `POST {projectUrl}/storage/v1/object/{bucket}/{path}`. Bucket публічний,
/// тому посилання на завантажений файл відкривається без автентифікації:
/// `{projectUrl}/storage/v1/object/public/{bucket}/{path}`. Право на запис
/// визначають політики Storage (див. `supabase/storage_policies.sql`).
class SupabaseStorageRepository implements StorageRepository {
  SupabaseStorageRepository({
    required String projectUrl,
    required String anonKey,
    this.bucket = 'eventory',
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _projectUrl = projectUrl.replaceAll(RegExp(r'(/rest/v1)?/*$'), ''),
       _anonKey = anonKey,
       _client = client ?? http.Client();

  final String _projectUrl;
  final String _anonKey;
  final String bucket;
  final Duration timeout;
  final http.Client _client;

  static final Random _random = Random();

  bool get isConfigured => _projectUrl.isNotEmpty && _anonKey.isNotEmpty;

  @override
  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  }) async {
    if (!isConfigured) {
      throw const StorageException(
        'Хмарне сховище не налаштовано. Додайте SUPABASE_URL і '
        'SUPABASE_ANON_KEY у файл env.json.',
      );
    }
    final problem = ImageRules.validate(fileName: fileName, size: bytes.length);
    if (problem != null) throw StorageException(problem);

    final extension = ImageRules.extensionOf(fileName);
    final objectPath = '${_cleanFolder(folder)}/${_uniqueName(extension)}';

    try {
      final response = await _client
          .post(
            Uri.parse('$_projectUrl/storage/v1/object/$bucket/$objectPath'),
            headers: {
              'apikey': _anonKey,
              // Старий (JWT) ключ передається ще й як токен; новий
              // publishable-ключ приймається лише в заголовку apikey.
              if (_anonKey.startsWith('eyJ'))
                'Authorization': 'Bearer $_anonKey',
              'Content-Type': ImageRules.mimeTypes[extension]!,
              'x-upsert': 'false',
            },
            body: bytes,
          )
          .timeout(timeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return publicUrl(objectPath);
      }
      throw StorageException(_messageFor(response.statusCode));
    } on TimeoutException {
      throw const StorageException(
        'Сервер не відповідає. Перевірте інтернет і спробуйте ще раз.',
      );
    } on http.ClientException {
      throw const StorageException(
        'Немає зʼєднання зі сховищем. Перевірте інтернет.',
      );
    }
  }

  /// Публічне посилання на об'єкт [objectPath] у bucket.
  String publicUrl(String objectPath) =>
      '$_projectUrl/storage/v1/object/public/$bucket/$objectPath';

  /// Прибирає зайві «/» і символи, які не можна вживати в шляху.
  static String _cleanFolder(String folder) {
    final parts = folder
        .split('/')
        .map((part) => part.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), ''))
        .where((part) => part.isNotEmpty);
    return parts.isEmpty ? 'uploads' : parts.join('/');
  }

  /// Унікальне ім'я файлу: час + випадкова частина, щоб не було колізій.
  static String _uniqueName(String extension) {
    final suffix = _random.nextInt(1 << 30).toRadixString(36);
    return '${DateTime.now().millisecondsSinceEpoch}-$suffix.$extension';
  }

  static String _messageFor(int statusCode) => switch (statusCode) {
    400 || 401 || 403 =>
      'Сховище відхилило завантаження. Перевірте політики доступу Storage.',
    404 => 'Bucket не знайдено. Створіть його в панелі Supabase.',
    413 => 'Файл завеликий для сховища.',
    _ => 'Не вдалося завантажити файл (код $statusCode). Спробуйте ще раз.',
  };
}
