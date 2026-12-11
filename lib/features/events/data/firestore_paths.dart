import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/error_reporter.dart';
import 'event_repository.dart';

/// Тип документа Firestore: плоска мапа «поле → значення».
typedef Json = Map<String, dynamic>;

/// Шляхи до колекцій користувача в Cloud Firestore.
///
/// Структура бази (усе належить власнику `uid`):
/// ```
/// users/{uid}                              профіль користувача
/// users/{uid}/events/{eventId}             подія
/// users/{uid}/events/{eventId}/guests/{id} гість події
/// users/{uid}/events/{eventId}/tasks/{id}  завдання події
/// ```
/// Ідентифікатор користувача береться в момент звернення до бази через
/// [currentUid], тому один набір репозиторіїв працює для різних сесій.
class FirestorePaths {
  FirestorePaths({
    required this.firestore,
    required String? Function() currentUid,
  }) : _currentUid = currentUid;

  final FirebaseFirestore firestore;
  final String? Function() _currentUid;

  /// Ідентифікатор поточного користувача.
  String get uid {
    final value = _currentUid();
    if (value == null) {
      throw const EventRepositoryException(
        'Сесія завершилась. Увійдіть повторно.',
      );
    }
    return value;
  }

  DocumentReference<Json> get userDoc => firestore.collection('users').doc(uid);

  CollectionReference<Json> get events => userDoc.collection('events');

  DocumentReference<Json> event(String eventId) => events.doc(eventId);

  CollectionReference<Json> guests(String eventId) =>
      event(eventId).collection('guests');

  CollectionReference<Json> tasks(String eventId) =>
      event(eventId).collection('tasks');
}

/// Виконує звернення до Firestore, перетворюючи помилки на
/// [EventRepositoryException] з текстом українською.
///
/// Через [timeout] запит не «висить» без мережі: Firestore ставить записи
/// у чергу й чекає на зʼєднання, а користувач має побачити помилку.
Future<T> guardFirestore<T>(
  Future<T> Function() action, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  try {
    return await action().timeout(timeout);
  } on TimeoutException {
    throw const EventRepositoryException(
      'Немає зʼєднання із сервером. Перевірте інтернет і спробуйте ще раз.',
    );
  } on FirebaseException catch (error, stackTrace) {
    final message = switch (error.code) {
      'permission-denied' => 'Немає доступу до даних. Увійдіть повторно.',
      'unavailable' ||
      'deadline-exceeded' => 'Сервер недоступний. Спробуйте пізніше.',
      'not-found' => 'Запис не знайдено. Можливо, його вже видалено.',
      _ => null,
    };
    if (message == null) {
      unawaited(
        ErrorReporter.recordError(
          error,
          stackTrace,
          reason: 'firestore:${error.code}',
        ),
      );
    }
    throw EventRepositoryException(
      message ?? 'Помилка сховища даних. Спробуйте ще раз.',
    );
  }
}
