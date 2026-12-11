part of 'event_form_bloc.dart';

/// Стани (State) [EventFormBloc].
sealed class EventFormState {
  const EventFormState();

  /// Триває запис у хмарне сховище — кнопки заблоковано.
  bool get isBusy => false;
}

/// Форма відкрита, збереження ще не запускалось.
final class EventFormInitial extends EventFormState {
  const EventFormInitial();
}

/// Нова подія записується в Firestore.
final class EventCreating extends EventFormState {
  const EventCreating();

  @override
  bool get isBusy => true;
}

/// Подію створено.
final class EventCreateSuccess extends EventFormState {
  const EventCreateSuccess(this.event);

  final EventModel event;
}

/// Створення не вдалося: [message] — причина українською.
final class EventCreateError extends EventFormState {
  const EventCreateError(this.message);

  final String message;
}

/// Зміни події записуються в Firestore.
final class EventUpdating extends EventFormState {
  const EventUpdating();

  @override
  bool get isBusy => true;
}

/// Зміни збережено.
final class EventUpdateSuccess extends EventFormState {
  const EventUpdateSuccess(this.event);

  final EventModel event;
}

/// Редагування не вдалося: [message] — причина українською.
final class EventUpdateError extends EventFormState {
  const EventUpdateError(this.message);

  final String message;
}
