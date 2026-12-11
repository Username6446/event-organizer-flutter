part of 'event_form_bloc.dart';

/// Події (Event) для [EventFormBloc].
sealed class EventFormEvent {
  const EventFormEvent(this.event);

  /// Подія з полів форми.
  final EventModel event;
}

/// Користувач натиснув «Створити подію».
final class EventCreateRequested extends EventFormEvent {
  const EventCreateRequested(super.event);
}

/// Користувач натиснув «Зберегти» у формі редагування.
final class EventUpdateRequested extends EventFormEvent {
  const EventUpdateRequested(super.event);
}
