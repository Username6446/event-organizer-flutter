import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/app_user.dart';
import '../../events/data/firestore_paths.dart';
import 'user_profile_repository.dart';

/// Профіль користувача в колекції `users` (документ `users/{uid}`).
///
/// Поля: `fullName`, `email`, `avatarUrl`, `createdAt`, `updatedAt`.
class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<void> saveProfile(AppUser user) {
    return guardFirestore(() async {
      final ref = _firestore.collection('users').doc(user.uid);
      final snapshot = await ref.get();
      await ref.set({
        'fullName': user.name,
        'email': user.email,
        'avatarUrl': user.photoUrl,
        // Дата створення записується лише один раз.
        if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }
}
