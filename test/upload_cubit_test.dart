import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:event_organizer/core/storage/storage_repository.dart';
import 'package:event_organizer/features/media/bloc/upload_cubit.dart';

import 'fakes/fake_storage_repository.dart';

void main() {
  late FakeStorageRepository storage;
  late UploadCubit cubit;

  final bytes = Uint8List.fromList([1, 2, 3]);

  setUp(() {
    storage = FakeStorageRepository();
    cubit = UploadCubit(storage);
  });

  tearDown(() => cubit.close());

  test('успішне завантаження повертає посилання', () async {
    final states = <UploadStatus>[];
    final subscription = cubit.stream.listen((s) => states.add(s.status));
    addTearDown(subscription.cancel);

    await cubit.upload(bytes: bytes, fileName: 'cover.png', folder: 'covers');
    // Події потоку доставляються асинхронно — чекаємо останню.
    await Future<void>.delayed(Duration.zero);

    expect(states, [UploadStatus.uploading, UploadStatus.success]);
    expect(cubit.state.url, 'https://storage.test/covers/cover.png');
    expect(storage.uploads, ['covers/cover.png']);
  });

  test('помилка сховища потрапляє в стан failure', () async {
    storage.nextFailure = const StorageException('Сховище недоступне');

    await cubit.upload(bytes: bytes, fileName: 'cover.png', folder: 'covers');

    expect(cubit.state.status, UploadStatus.failure);
    expect(cubit.state.message, 'Сховище недоступне');
    expect(cubit.state.url, isNull);
  });

  test('недозволений формат відхиляється до відправлення', () async {
    await cubit.upload(bytes: bytes, fileName: 'notes.pdf', folder: 'covers');

    expect(cubit.state.status, UploadStatus.failure);
    expect(storage.uploads, isEmpty);
  });

  test('завеликий файл відхиляється', () async {
    final big = Uint8List(ImageRules.maxBytes + 1);

    await cubit.upload(bytes: big, fileName: 'big.jpg', folder: 'covers');

    expect(cubit.state.status, UploadStatus.failure);
    expect(cubit.state.message, contains('5 МБ'));
  });

  test('reset повертає початковий стан', () async {
    await cubit.upload(bytes: bytes, fileName: 'cover.png', folder: 'covers');
    cubit.reset();

    expect(cubit.state.status, UploadStatus.idle);
    expect(cubit.state.url, isNull);
  });
}
