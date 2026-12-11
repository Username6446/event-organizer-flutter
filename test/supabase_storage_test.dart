import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:event_organizer/core/storage/storage_repository.dart';
import 'package:event_organizer/core/storage/supabase_storage_repository.dart';

void main() {
  final bytes = Uint8List.fromList(utf8.encode('image'));

  SupabaseStorageRepository build(MockClient client, {String key = 'sb_key'}) {
    return SupabaseStorageRepository(
      projectUrl: 'https://demo.supabase.co/',
      anonKey: key,
      client: client,
    );
  }

  test(
    'завантаження відправляє POST у bucket і повертає публічне посилання',
    () async {
      late http.Request sent;
      final repository = build(
        MockClient((request) async {
          sent = request;
          return http.Response('{"Key":"eventory/covers/x.png"}', 200);
        }),
      );

      final url = await repository.uploadImage(
        bytes: bytes,
        fileName: 'Моя обкладинка.PNG',
        folder: 'covers',
      );

      expect(sent.method, 'POST');
      expect(
        sent.url.toString(),
        startsWith(
          'https://demo.supabase.co/storage/v1/object/eventory/covers/',
        ),
      );
      expect(sent.headers['apikey'], 'sb_key');
      expect(sent.headers['Content-Type'], 'image/png');
      expect(sent.bodyBytes, bytes);
      expect(
        url,
        startsWith(
          'https://demo.supabase.co/storage/v1/object/public/eventory/covers/',
        ),
      );
      expect(url, endsWith('.png'));
    },
  );

  test('JWT-ключ додатково передається в заголовку Authorization', () async {
    late http.Request sent;
    final repository = build(
      MockClient((request) async {
        sent = request;
        return http.Response('{}', 200);
      }),
      key: 'eyJ.header.sign',
    );

    await repository.uploadImage(
      bytes: bytes,
      fileName: 'a.jpg',
      folder: 'avatars/u1',
    );

    expect(sent.headers['Authorization'], 'Bearer eyJ.header.sign');
  });

  test('відмова сервера перетворюється на StorageException', () async {
    final repository = build(MockClient((_) async => http.Response('{}', 403)));

    expect(
      () => repository.uploadImage(
        bytes: bytes,
        fileName: 'a.png',
        folder: 'covers',
      ),
      throwsA(
        isA<StorageException>().having(
          (e) => e.message,
          'message',
          contains('політики'),
        ),
      ),
    );
  });

  test('без налаштувань сховище не відправляє запитів', () async {
    var called = false;
    final repository = SupabaseStorageRepository(
      projectUrl: '',
      anonKey: '',
      client: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      repository.uploadImage(bytes: bytes, fileName: 'a.png', folder: 'x'),
      throwsA(isA<StorageException>()),
    );
    expect(called, isFalse);
  });

  test('не-зображення відхиляється без запиту', () async {
    var called = false;
    final repository = build(
      MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      repository.uploadImage(bytes: bytes, fileName: 'a.exe', folder: 'x'),
      throwsA(isA<StorageException>()),
    );
    expect(called, isFalse);
  });
}
