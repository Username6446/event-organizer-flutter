import '../../../models/app_user.dart';

/// Контракт збереження профілю користувача в базі даних (об'єкт «Користувач»
/// зі специфікації Лаби 2: ім'я, email, посилання на аватар, дата створення).
///
/// Паролі тут не зберігаються — ними керує Firebase Authentication.
abstract interface class UserProfileRepository {
  /// Створює або оновлює документ профілю користувача [user].
  Future<void> saveProfile(AppUser user);
}

/// Реалізація в пам'яті для тестів: запам'ятовує останній збережений профіль.
class InMemoryUserProfileRepository implements UserProfileRepository {
  final Map<String, AppUser> saved = {};

  @override
  Future<void> saveProfile(AppUser user) async {
    saved[user.uid] = user;
  }
}
