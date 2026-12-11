import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/storage_repository.dart';

part 'upload_state.dart';

/// Завантаження зображення в хмарне сховище (ФВ 4 і ФВ 6: аватар профілю
/// та обкладинка події).
///
/// Файл перевіряється за [ImageRules] ще до відправлення, а передачу
/// виконує [StorageRepository]. Екран слухає стан: під час [UploadStatus.uploading]
/// показує прогрес, після [UploadStatus.success] бере готове посилання [UploadState.url].
class UploadCubit extends Cubit<UploadState> {
  UploadCubit(StorageRepository repository)
    : _repository = repository,
      super(const UploadState());

  final StorageRepository _repository;

  Future<void> upload({
    required Uint8List bytes,
    required String fileName,
    required String folder,
  }) async {
    if (state.isUploading) return;

    final problem = ImageRules.validate(fileName: fileName, size: bytes.length);
    if (problem != null) {
      emit(UploadState(status: UploadStatus.failure, message: problem));
      return;
    }

    emit(const UploadState(status: UploadStatus.uploading));
    try {
      final url = await _repository.uploadImage(
        bytes: bytes,
        fileName: fileName,
        folder: folder,
      );
      emit(UploadState(status: UploadStatus.success, url: url));
    } on StorageException catch (error) {
      emit(UploadState(status: UploadStatus.failure, message: error.message));
    } catch (_) {
      emit(
        const UploadState(
          status: UploadStatus.failure,
          message: 'Не вдалося завантажити файл. Спробуйте ще раз.',
        ),
      );
    }
  }

  /// Повертає стан «нічого не завантажується».
  void reset() => emit(const UploadState());
}
