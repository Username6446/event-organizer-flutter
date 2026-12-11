import '../../../models/guest_model.dart';
import 'event_repository.dart';
import 'firestore_mapper.dart';
import 'firestore_paths.dart';

/// Репозиторій гостей: вкладена колекція `users/{uid}/events/{eventId}/guests`.
class FirestoreGuestRepository implements GuestRepository {
  FirestoreGuestRepository(this._paths);

  final FirestorePaths _paths;

  @override
  Future<List<GuestModel>> fetchGuests(String eventId) {
    return guardFirestore(() async {
      final snapshot = await _paths.guests(eventId).get();
      return [
        for (final doc in snapshot.docs)
          FirestoreMapper.guestFromMap(doc.id, doc.data()),
      ];
    });
  }

  @override
  Future<void> saveGuest(String eventId, GuestModel guest) {
    return guardFirestore(
      () => _paths
          .guests(eventId)
          .doc(guest.id)
          .set(FirestoreMapper.guestToMap(eventId, guest)),
    );
  }

  @override
  Future<void> deleteGuest(String eventId, String guestId) {
    return guardFirestore(() => _paths.guests(eventId).doc(guestId).delete());
  }
}
