import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/event_model.dart';
import '../data/event_repository.dart';

part 'event_form_event.dart';
part 'event_form_state.dart';

/// BLoC форми події: створення та редагування (ФВ 6, завдання 7 Лаби 6).
///
/// На відміну від швидких змін у списках, збереження події йде через хмару
/// й має видимі етапи: форма показує прогрес, а закривається лише після
/// успішного запису. Стани: [EventFormInitial] → [EventCreating] /
/// [EventUpdating] → [EventCreateSuccess] / [EventUpdateSuccess] або
/// [EventCreateError] / [EventUpdateError].
class EventFormBloc extends Bloc<EventFormEvent, EventFormState> {
  EventFormBloc(EventRepository repository)
    : _repository = repository,
      super(const EventFormInitial()) {
    on<EventCreateRequested>(_onCreateRequested);
    on<EventUpdateRequested>(_onUpdateRequested);
  }

  final EventRepository _repository;

  Future<void> _onCreateRequested(
    EventCreateRequested event,
    Emitter<EventFormState> emit,
  ) async {
    if (state.isBusy) return;
    emit(const EventCreating());
    try {
      final created = await _repository.createEvent(event.event);
      emit(EventCreateSuccess(created));
    } catch (error) {
      emit(EventCreateError(_errorText(error)));
    }
  }

  Future<void> _onUpdateRequested(
    EventUpdateRequested event,
    Emitter<EventFormState> emit,
  ) async {
    if (state.isBusy) return;
    emit(const EventUpdating());
    try {
      final updated = await _repository.updateEvent(event.event);
      emit(EventUpdateSuccess(updated));
    } catch (error) {
      emit(EventUpdateError(_errorText(error)));
    }
  }

  static String _errorText(Object error) => error is EventRepositoryException
      ? error.message
      : 'Не вдалося зберегти подію. Спробуйте ще раз.';
}
