import '../../../core/data/mock_data.dart';
import '../../../models/event_model.dart';
import '../../../models/guest_model.dart';
import '../../../models/task_model.dart';
import 'event_repository.dart';

/// Реалізація репозиторіїв, що зберігає дані в оперативній пам'яті.
///
/// Стартовий вміст — захардкоджені дані [MockData]. У застосунку дані
/// живуть у Cloud Firestore, а цей клас потрібен для тестів і запуску без
/// мережі. Затримка [latency] імітує запит до сервера (у тестах передається
/// Duration.zero). Поведінка збігається з Firestore-реалізаціями: оновлення
/// події не чіпає гостей і завдання, ними керують окремі методи.
class InMemoryEventRepository
    implements EventRepository, GuestRepository, TaskRepository {
  InMemoryEventRepository({
    List<EventModel>? initialEvents,
    this.latency = const Duration(milliseconds: 600),
  }) : _events = List.of(initialEvents ?? MockData.events);

  final Duration latency;
  final List<EventModel> _events;

  Future<void> _delay() => Future<void>.delayed(latency);

  int _indexOf(String eventId) {
    final index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) {
      throw const EventRepositoryException('Подію не знайдено');
    }
    return index;
  }

  @override
  Future<List<EventModel>> fetchEvents() async {
    await _delay();
    return List.unmodifiable(_events);
  }

  @override
  Future<EventModel> createEvent(EventModel event) async {
    await _delay();
    _events.add(event);
    return event;
  }

  @override
  Future<EventModel> updateEvent(EventModel event) async {
    await _delay();
    final index = _indexOf(event.id);
    final stored = _events[index];
    _events[index] = event.copyWith(guests: stored.guests, tasks: stored.tasks);
    return _events[index];
  }

  @override
  Future<void> deleteEvent(String eventId) async {
    await _delay();
    _events.removeWhere((e) => e.id == eventId);
  }

  @override
  Future<List<GuestModel>> fetchGuests(String eventId) async {
    await _delay();
    return List.unmodifiable(_events[_indexOf(eventId)].guests);
  }

  @override
  Future<void> saveGuest(String eventId, GuestModel guest) async {
    await _delay();
    final index = _indexOf(eventId);
    final current = _events[index];
    final exists = current.guests.any((g) => g.id == guest.id);
    _events[index] = current.copyWith(
      guests: exists
          ? [for (final g in current.guests) g.id == guest.id ? guest : g]
          : [...current.guests, guest],
    );
  }

  @override
  Future<void> deleteGuest(String eventId, String guestId) async {
    await _delay();
    final index = _indexOf(eventId);
    final current = _events[index];
    _events[index] = current.copyWith(
      guests: current.guests.where((g) => g.id != guestId).toList(),
    );
  }

  @override
  Future<List<TaskModel>> fetchTasks(String eventId) async {
    await _delay();
    return List.unmodifiable(_events[_indexOf(eventId)].tasks);
  }

  @override
  Future<void> saveTask(String eventId, TaskModel task) async {
    await _delay();
    final index = _indexOf(eventId);
    final current = _events[index];
    final exists = current.tasks.any((t) => t.id == task.id);
    _events[index] = current.copyWith(
      tasks: exists
          ? [for (final t in current.tasks) t.id == task.id ? task : t]
          : [...current.tasks, task],
    );
  }

  @override
  Future<void> deleteTask(String eventId, String taskId) async {
    await _delay();
    final index = _indexOf(eventId);
    final current = _events[index];
    _events[index] = current.copyWith(
      tasks: current.tasks.where((t) => t.id != taskId).toList(),
    );
  }
}
