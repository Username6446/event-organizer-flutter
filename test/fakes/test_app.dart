import 'package:event_organizer/app.dart';
import 'package:event_organizer/core/services/analytics_service.dart';
import 'package:event_organizer/core/storage/storage_repository.dart';
import 'package:event_organizer/features/auth/data/auth_repository.dart';
import 'package:event_organizer/features/events/data/in_memory_event_repository.dart';
import 'package:event_organizer/features/profile/data/user_profile_repository.dart';
import 'package:event_organizer/features/settings/data/settings_repository.dart';

import 'fake_storage_repository.dart';

/// Збирає застосунок із репозиторіями в пам'яті (без Firebase і мережі).
EventOrganizerApp buildTestApp({
  required AuthRepository authRepository,
  required SettingsRepository settingsRepository,
  InMemoryEventRepository? events,
  StorageRepository? storage,
  UserProfileRepository? profiles,
}) {
  final data = events ?? InMemoryEventRepository(latency: Duration.zero);
  return EventOrganizerApp(
    authRepository: authRepository,
    eventRepository: data,
    guestRepository: data,
    taskRepository: data,
    userProfileRepository: profiles ?? InMemoryUserProfileRepository(),
    storageRepository: storage ?? FakeStorageRepository(),
    settingsRepository: settingsRepository,
    analytics: AnalyticsService.disabled(),
  );
}
