import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/event_model.dart';
import '../../../models/guest_model.dart';
import '../../../models/task_model.dart';
import '../data/event_repository.dart';

part 'events_event.dart';
part 'events_state.dart';

/// BLoC подій: завантаження списку та зміни подій, гостей і завдань.
///
/// Отримує репозиторії через конструктор (Dependency Injection), тому
/// працює з інтерфейсами, а не з Firestore напряму. Створення й редагування
/// самої події виконує [EventFormBloc], а сюди надходить готовий результат
/// ([EventStored]). Видалення, гості та завдання змінюються одразу
/// (оптимістичне оновлення), а якщо хмарне сховище поверне помилку —
/// стан відкочується і показується повідомлення.
class EventsBloc extends Bloc<EventsEvent, EventsState> {
  EventsBloc({
    required EventRepository events,
    required GuestRepository guests,
    required TaskRepository tasks,
  }) : _events = events,
       _guests = guests,
       _tasks = tasks,
       super(const EventsState()) {
    on<EventsLoadRequested>(_onLoadRequested);
    on<EventStored>(_onEventStored);
    on<EventDeleted>(_onEventDeleted);
    on<GuestSaved>(_onGuestSaved);
    on<GuestStatusChanged>(_onGuestStatusChanged);
    on<GuestDeleted>(_onGuestDeleted);
    on<TaskSaved>(_onTaskSaved);
    on<TaskToggled>(_onTaskToggled);
    on<TaskDeleted>(_onTaskDeleted);
  }

  final EventRepository _events;
  final GuestRepository _guests;
  final TaskRepository _tasks;

  static const _saveError = 'Не вдалося зберегти зміни. Спробуйте ще раз.';

  Future<void> _onLoadRequested(
    EventsLoadRequested event,
    Emitter<EventsState> emit,
  ) async {
    // Список очищується, щоб після зміни користувача не лишалися чужі події.
    emit(state.copyWith(status: EventsStatus.loading, events: const []));
    try {
      final events = await _events.fetchEvents();
      emit(state.copyWith(status: EventsStatus.success, events: events));
    } catch (error) {
      emit(
        state.copyWith(
          status: EventsStatus.failure,
          errorMessage: error is EventRepositoryException
              ? error.message
              : 'Не вдалося завантажити події. Спробуйте ще раз.',
        ),
      );
    }
  }

  void _onEventStored(EventStored event, Emitter<EventsState> emit) {
    final stored = event.event;
    final exists = state.eventById(stored.id) != null;
    // Гості й завдання не входять до форми події — беремо їх зі стану.
    final events = exists
        ? [
            for (final e in state.events)
              e.id == stored.id
                  ? stored.copyWith(guests: e.guests, tasks: e.tasks)
                  : e,
          ]
        : [...state.events, stored];
    emit(
      state
          .copyWith(events: events)
          .withMessage(
            event.isNew
                ? 'Подію «${stored.title}» створено'
                : 'Зміни в події збережено',
          ),
    );
  }

  Future<void> _onEventDeleted(
    EventDeleted event,
    Emitter<EventsState> emit,
  ) async {
    final deleted = state.eventById(event.eventId);
    if (deleted == null) return;

    emit(state.copyWith(events: _without(state.events, deleted.id)));
    try {
      await _events.deleteEvent(deleted.id);
      emit(state.withMessage('Подію «${deleted.title}» видалено'));
    } catch (error) {
      emit(
        state
            .copyWith(events: [...state.events, deleted])
            .withMessage(_errorText(error)),
      );
    }
  }

  Future<void> _onGuestSaved(GuestSaved event, Emitter<EventsState> emit) {
    final guest = event.guest;
    return _changeEvent(
      event.eventId,
      (current) {
        final exists = current.guests.any((g) => g.id == guest.id);
        return current.copyWith(
          guests: exists
              ? [for (final g in current.guests) g.id == guest.id ? guest : g]
              : [...current.guests, guest],
        );
      },
      emit,
      persist: () => _guests.saveGuest(event.eventId, guest),
      successMessage: 'Гостя «${guest.name}» збережено',
    );
  }

  Future<void> _onGuestStatusChanged(
    GuestStatusChanged event,
    Emitter<EventsState> emit,
  ) {
    final stored = state.eventById(event.eventId);
    GuestModel? changed;
    for (final guest in stored?.guests ?? const <GuestModel>[]) {
      if (guest.id == event.guestId) {
        changed = guest.copyWith(status: event.status);
      }
    }
    if (changed == null) return Future.value();

    final updatedGuest = changed;
    return _changeEvent(
      event.eventId,
      (current) => current.copyWith(
        guests: [
          for (final g in current.guests)
            g.id == event.guestId ? updatedGuest : g,
        ],
      ),
      emit,
      persist: () => _guests.saveGuest(event.eventId, updatedGuest),
    );
  }

  Future<void> _onGuestDeleted(GuestDeleted event, Emitter<EventsState> emit) {
    return _changeEvent(
      event.eventId,
      (current) => current.copyWith(
        guests: current.guests.where((g) => g.id != event.guestId).toList(),
      ),
      emit,
      persist: () => _guests.deleteGuest(event.eventId, event.guestId),
      successMessage: 'Гостя видалено',
    );
  }

  Future<void> _onTaskSaved(TaskSaved event, Emitter<EventsState> emit) {
    final task = event.task;
    return _changeEvent(
      event.eventId,
      (current) {
        final exists = current.tasks.any((t) => t.id == task.id);
        return current.copyWith(
          tasks: exists
              ? [for (final t in current.tasks) t.id == task.id ? task : t]
              : [...current.tasks, task],
        );
      },
      emit,
      persist: () => _tasks.saveTask(event.eventId, task),
      successMessage: 'Завдання збережено',
    );
  }

  Future<void> _onTaskToggled(TaskToggled event, Emitter<EventsState> emit) {
    final stored = state.eventById(event.eventId);
    TaskModel? toggled;
    for (final task in stored?.tasks ?? const <TaskModel>[]) {
      if (task.id == event.taskId) {
        toggled = task.copyWith(isCompleted: !task.isCompleted);
      }
    }
    if (toggled == null) return Future.value();

    final updatedTask = toggled;
    return _changeEvent(
      event.eventId,
      (current) => current.copyWith(
        tasks: [
          for (final t in current.tasks) t.id == event.taskId ? updatedTask : t,
        ],
      ),
      emit,
      persist: () => _tasks.saveTask(event.eventId, updatedTask),
    );
  }

  Future<void> _onTaskDeleted(TaskDeleted event, Emitter<EventsState> emit) {
    return _changeEvent(
      event.eventId,
      (current) => current.copyWith(
        tasks: current.tasks.where((t) => t.id != event.taskId).toList(),
      ),
      emit,
      persist: () => _tasks.deleteTask(event.eventId, event.taskId),
      successMessage: 'Завдання видалено',
    );
  }

  /// Спільна логіка зміни однієї події: оптимістичний emit, збереження
  /// через [persist] (відповідний репозиторій), відкат у разі помилки.
  Future<void> _changeEvent(
    String eventId,
    EventModel Function(EventModel current) change,
    Emitter<EventsState> emit, {
    required Future<void> Function() persist,
    String? successMessage,
  }) async {
    final current = state.eventById(eventId);
    if (current == null) return;

    final updated = change(current);
    emit(state.copyWith(events: _replace(state.events, updated)));
    try {
      await persist();
      if (successMessage != null) emit(state.withMessage(successMessage));
    } catch (error) {
      emit(
        state
            .copyWith(events: _replace(state.events, current))
            .withMessage(_errorText(error)),
      );
    }
  }

  static List<EventModel> _replace(List<EventModel> events, EventModel event) =>
      [for (final e in events) e.id == event.id ? event : e];

  static List<EventModel> _without(List<EventModel> events, String id) =>
      events.where((e) => e.id != id).toList();

  static String _errorText(Object error) =>
      error is EventRepositoryException ? error.message : _saveError;
}
