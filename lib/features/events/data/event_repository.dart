import '../../../models/event_model.dart';
import '../../../models/guest_model.dart';
import '../../../models/task_model.dart';

/// Контракт доступу до колекції подій.
///
/// BLoC працює лише з цим інтерфейсом, тому джерело даних можна замінити
/// (Cloud Firestore ↔ пам'ять у тестах) без змін у бізнес-логіці та інтерфейсі.
/// Гості й завдання зберігаються у вкладених колекціях події та мають власні
/// репозиторії ([GuestRepository], [TaskRepository]).
abstract interface class EventRepository {
  /// Завантажує всі події поточного користувача разом із гостями й завданнями.
  Future<List<EventModel>> fetchEvents();

  /// Створює нову подію та повертає збережений об'єкт.
  Future<EventModel> createEvent(EventModel event);

  /// Оновлює поля події. Гостей і завдання не змінює — для них є
  /// [GuestRepository] і [TaskRepository].
  Future<EventModel> updateEvent(EventModel event);

  /// Видаляє подію разом із прив'язаними гостями й завданнями.
  Future<void> deleteEvent(String eventId);
}

/// Контракт доступу до вкладеної колекції гостей події.
abstract interface class GuestRepository {
  /// Завантажує гостей події.
  Future<List<GuestModel>> fetchGuests(String eventId);

  /// Додає нового або оновлює наявного гостя.
  Future<void> saveGuest(String eventId, GuestModel guest);

  /// Видаляє гостя з події.
  Future<void> deleteGuest(String eventId, String guestId);
}

/// Контракт доступу до вкладеної колекції завдань події.
abstract interface class TaskRepository {
  /// Завантажує завдання події.
  Future<List<TaskModel>> fetchTasks(String eventId);

  /// Додає нове або оновлює наявне завдання.
  Future<void> saveTask(String eventId, TaskModel task);

  /// Видаляє завдання з події.
  Future<void> deleteTask(String eventId, String taskId);
}

/// Помилка роботи з даними подій (текст українською для користувача).
class EventRepositoryException implements Exception {
  const EventRepositoryException(this.message);

  final String message;

  @override
  String toString() => 'EventRepositoryException($message)';
}
