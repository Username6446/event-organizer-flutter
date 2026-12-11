import 'package:flutter_test/flutter_test.dart';

import 'package:event_organizer/core/theme/app_colors.dart';
import 'package:event_organizer/features/events/bloc/event_form_bloc.dart';
import 'package:event_organizer/features/events/data/event_repository.dart';
import 'package:event_organizer/features/events/data/in_memory_event_repository.dart';
import 'package:event_organizer/models/event_model.dart';

/// Репозиторій, що не може записати подію в хмару.
class _OfflineRepository extends InMemoryEventRepository {
  _OfflineRepository() : super(latency: Duration.zero);

  @override
  Future<EventModel> createEvent(EventModel event) async {
    throw const EventRepositoryException('Немає зʼєднання із сервером');
  }

  @override
  Future<EventModel> updateEvent(EventModel event) async {
    throw const EventRepositoryException('Немає зʼєднання із сервером');
  }
}

void main() {
  final event = EventModel(
    id: 'form-1',
    title: 'Тестова подія',
    category: 'Інше',
    date: DateTime(2026, 12, 20, 18),
    location: 'Львів',
    gradient: AppColors.gradientBlue,
  );

  test('початковий стан — EventFormInitial', () {
    final bloc = EventFormBloc(InMemoryEventRepository(latency: Duration.zero));
    addTearDown(bloc.close);

    expect(bloc.state, isA<EventFormInitial>());
    expect(bloc.state.isBusy, isFalse);
  });

  test('створення: EventCreating → EventCreateSuccess', () async {
    final repository = InMemoryEventRepository(latency: Duration.zero);
    final bloc = EventFormBloc(repository);
    addTearDown(bloc.close);

    final states = <Type>[];
    final subscription = bloc.stream.listen((s) => states.add(s.runtimeType));
    addTearDown(subscription.cancel);

    bloc.add(EventCreateRequested(event));
    final done = await bloc.stream.firstWhere((s) => s is EventCreateSuccess);

    expect((done as EventCreateSuccess).event.id, 'form-1');
    expect(states, [EventCreating, EventCreateSuccess]);
    final stored = await repository.fetchEvents();
    expect(stored.any((e) => e.id == 'form-1'), isTrue);
  });

  test('редагування: EventUpdating → EventUpdateSuccess', () async {
    final repository = InMemoryEventRepository(latency: Duration.zero);
    final bloc = EventFormBloc(repository);
    addTearDown(bloc.close);

    final existing = (await repository.fetchEvents()).first;
    bloc.add(EventUpdateRequested(existing.copyWith(title: 'Інша назва')));
    final done = await bloc.stream.firstWhere((s) => s is EventUpdateSuccess);

    expect((done as EventUpdateSuccess).event.title, 'Інша назва');
    final stored = await repository.fetchEvents();
    expect(stored.firstWhere((e) => e.id == existing.id).title, 'Інша назва');
  });

  test('помилка запису: EventCreateError із текстом причини', () async {
    final bloc = EventFormBloc(_OfflineRepository());
    addTearDown(bloc.close);

    bloc.add(EventCreateRequested(event));
    final failed = await bloc.stream.firstWhere((s) => s is EventCreateError);

    expect((failed as EventCreateError).message, 'Немає зʼєднання із сервером');
    expect(failed.isBusy, isFalse);
  });

  test('помилка оновлення: EventUpdateError', () async {
    final bloc = EventFormBloc(_OfflineRepository());
    addTearDown(bloc.close);

    bloc.add(EventUpdateRequested(event));
    final failed = await bloc.stream.firstWhere((s) => s is EventUpdateError);

    expect((failed as EventUpdateError).message, 'Немає зʼєднання із сервером');
  });
}
