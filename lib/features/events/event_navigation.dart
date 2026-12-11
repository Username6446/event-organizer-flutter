import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/storage/storage_repository.dart';
import '../../models/event_model.dart';
import '../media/bloc/upload_cubit.dart';
import 'bloc/event_form_bloc.dart';
import 'data/event_repository.dart';
import 'event_details_screen.dart';
import 'event_form_screen.dart';

/// Відкриває екран перегляду події.
///
/// EventsBloc надається над MaterialApp, тому новий маршрут має до нього
/// доступ без додаткового BlocProvider.value.
Future<void> openEventDetails(BuildContext context, String eventId) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'event_details'),
      builder: (_) => EventDetailsScreen(eventId: eventId),
    ),
  );
}

/// Відкриває форму створення ([event] = null) або редагування події.
///
/// Менеджери форми ([EventFormBloc] — збереження події, [UploadCubit] —
/// завантаження обкладинки) живуть лише поки відкритий екран, тому
/// створюються тут, а залежності беруться з RepositoryProvider над
/// MaterialApp. [context] — контекст екрана, що відкриває форму.
Future<void> openEventForm(BuildContext context, {EventModel? event}) {
  final events = context.read<EventRepository>();
  final storage = context.read<StorageRepository>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: RouteSettings(
        name: event == null ? 'event_create' : 'event_edit',
      ),
      fullscreenDialog: true,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => EventFormBloc(events)),
          BlocProvider(create: (_) => UploadCubit(storage)),
        ],
        child: EventFormScreen(event: event),
      ),
    ),
  );
}
