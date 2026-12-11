import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/event_model.dart';
import 'event_repository.dart';
import 'firestore_mapper.dart';
import 'firestore_paths.dart';

/// Репозиторій подій на основі Cloud Firestore.
///
/// Подія — документ у колекції `users/{uid}/events`, її гості й завдання —
/// вкладені колекції (див. [FirestorePaths]). Для них є окремі репозиторії,
/// тому [updateEvent] змінює лише поля самої події.
class FirestoreEventRepository implements EventRepository {
  FirestoreEventRepository(this._paths);

  final FirestorePaths _paths;

  /// Ліміт операцій в одному пакетному записі Firestore — 500.
  static const int _batchLimit = 400;

  @override
  Future<List<EventModel>> fetchEvents() {
    return guardFirestore(() async {
      final snapshot = await _paths.events.orderBy('dateTime').get();
      return Future.wait(snapshot.docs.map(_withSubcollections));
    });
  }

  /// Дозавантажує гостей і завдання події (вкладені колекції).
  Future<EventModel> _withSubcollections(
    QueryDocumentSnapshot<Json> doc,
  ) async {
    final results = await Future.wait([
      doc.reference.collection('guests').get(),
      doc.reference.collection('tasks').get(),
    ]);
    return FirestoreMapper.eventFromMap(
      doc.id,
      doc.data(),
      guests: [
        for (final guest in results[0].docs)
          FirestoreMapper.guestFromMap(guest.id, guest.data()),
      ],
      tasks: [
        for (final task in results[1].docs)
          FirestoreMapper.taskFromMap(task.id, task.data()),
      ],
    );
  }

  @override
  Future<EventModel> createEvent(EventModel event) {
    return guardFirestore(() async {
      final batch = _paths.firestore.batch();
      batch.set(_paths.event(event.id), {
        ...FirestoreMapper.eventToMap(event, creatorId: _paths.uid),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      for (final guest in event.guests) {
        batch.set(
          _paths.guests(event.id).doc(guest.id),
          FirestoreMapper.guestToMap(event.id, guest),
        );
      }
      for (final task in event.tasks) {
        batch.set(
          _paths.tasks(event.id).doc(task.id),
          FirestoreMapper.taskToMap(event.id, task),
        );
      }
      await batch.commit();
      return event;
    });
  }

  @override
  Future<EventModel> updateEvent(EventModel event) {
    return guardFirestore(() async {
      await _paths.event(event.id).update({
        ...FirestoreMapper.eventToMap(event, creatorId: _paths.uid),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return event;
    });
  }

  @override
  Future<void> deleteEvent(String eventId) {
    return guardFirestore(() async {
      // Firestore не видаляє вкладені колекції разом із документом, тому
      // гості й завдання видаляються явно, а подія — останньою.
      final eventRef = _paths.event(eventId);
      final guests = await eventRef.collection('guests').get();
      final tasks = await eventRef.collection('tasks').get();
      final refs = <DocumentReference<Json>>[
        for (final doc in guests.docs) doc.reference,
        for (final doc in tasks.docs) doc.reference,
        eventRef,
      ];

      for (var i = 0; i < refs.length; i += _batchLimit) {
        final batch = _paths.firestore.batch();
        for (final ref in refs.skip(i).take(_batchLimit)) {
          batch.delete(ref);
        }
        await batch.commit();
      }
    });
  }
}
