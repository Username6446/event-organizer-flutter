part of 'upload_cubit.dart';

/// Етап завантаження файлу.
enum UploadStatus { idle, uploading, success, failure }

/// Стан [UploadCubit].
class UploadState {
  const UploadState({this.status = UploadStatus.idle, this.url, this.message});

  final UploadStatus status;

  /// Публічне посилання на завантажений файл (для success).
  final String? url;

  /// Причина помилки українською (для failure).
  final String? message;

  bool get isUploading => status == UploadStatus.uploading;
}
