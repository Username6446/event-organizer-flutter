import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/services/analytics_service.dart';
import 'core/storage/supabase_storage_repository.dart';
import 'features/auth/data/firebase_auth_repository.dart';
import 'features/events/data/firestore_event_repository.dart';
import 'features/events/data/firestore_guest_repository.dart';
import 'features/events/data/firestore_paths.dart';
import 'features/events/data/firestore_task_repository.dart';
import 'features/profile/data/firestore_user_profile_repository.dart';
import 'features/settings/data/settings_repository.dart';
import 'firebase_options.dart';

/// Точка входу в програму.
///
/// Якщо задано SENTRY_DSN (`--dart-define-from-file=env.json`), застосунок
/// запускається всередині SentryFlutter.init. Sentry сам підключає
/// FlutterError.onError (помилки фреймворку) і PlatformDispatcher.onError
/// (неперехоплені асинхронні помилки) — аналог налаштування Crashlytics.
Future<void> main() async {
  if (!AppConfig.isSentryEnabled) {
    await _runApp();
    return;
  }

  await SentryFlutter.init((options) {
    options.dsn = AppConfig.sentryDsn;
    options.environment = AppConfig.appEnv;
    options.sendDefaultPii = false;
  }, appRunner: _runApp);
}

Future<void> _runApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.enableLogging) {
    debugPrint('Середовище: ${AppConfig.appEnv} (${AppConfig.appName})');
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final analytics = AnalyticsService(FirebaseAnalytics.instance);
  final authRepository = FirebaseAuthRepository(analytics: analytics);
  // Локальне сховище налаштувань (SharedPreferences → localStorage на Web).
  final settingsRepository = await SettingsRepository.create();

  // Дані подій, гостей і завдань — у Cloud Firestore (users/{uid}/events/…).
  // Ідентифікатор власника береться з поточної сесії Firebase Auth.
  final firestore = FirebaseFirestore.instance;
  final paths = FirestorePaths(
    firestore: firestore,
    currentUid: () => authRepository.currentUser?.uid,
  );

  // Файли (аватари, обкладинки) — у хмарному сховищі Supabase Storage.
  final storageRepository = SupabaseStorageRepository(
    projectUrl: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
    bucket: AppConfig.supabaseBucket,
  );

  final Widget app = EventOrganizerApp(
    authRepository: authRepository,
    eventRepository: FirestoreEventRepository(paths),
    guestRepository: FirestoreGuestRepository(paths),
    taskRepository: FirestoreTaskRepository(paths),
    userProfileRepository: FirestoreUserProfileRepository(firestore),
    storageRepository: storageRepository,
    settingsRepository: settingsRepository,
    analytics: analytics,
  );

  runApp(AppConfig.isSentryEnabled ? SentryWidget(child: app) : app);
}
