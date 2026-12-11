import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Зображення, яке користувач вибрав у файловій системі.
class PickedImage {
  const PickedImage({required this.bytes, required this.name});

  final Uint8List bytes;

  /// Ім'я файлу з розширенням (за ним визначається тип).
  final String name;
}

/// Відкриває системний діалог вибору зображення (на Web — вікно вибору
/// файлу браузера). Повертає null, якщо користувач нічого не вибрав.
Future<PickedImage?> pickImageFromDevice() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 85,
  );
  if (file == null) return null;

  final bytes = await file.readAsBytes();
  return PickedImage(bytes: bytes, name: _nameWithExtension(file));
}

/// Якщо браузер віддав файл без розширення, воно береться з MIME-типу.
String _nameWithExtension(XFile file) {
  if (file.name.contains('.')) return file.name;
  final mime = file.mimeType ?? '';
  final extension = mime.startsWith('image/') ? mime.substring(6) : '';
  return extension.isEmpty ? file.name : '${file.name}.$extension';
}
