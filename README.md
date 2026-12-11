# Eventory — органайзер невеликих подій

Flutter Web застосунок для планування невеликих подій: дні народження,
корпоративи, пікніки. Список гостей, чек-лист завдань та нагадування.

Проєкт виконується в межах курсу «Кросплатформне програмування»
(Національний університет «Львівська політехніка», варіант 14).

## Стан

**Лабораторна робота №6** — синхронізація даних із хмарою, файли та медіа:

- **Cloud Firestore**: профіль `users/{uid}`, події `users/{uid}/events/{id}` з вкладеними
  колекціями `guests` і `tasks`; правила доступу — `firestore.rules` (лише власник);
- репозиторії `EventRepository`, `GuestRepository`, `TaskRepository`, `UserProfileRepository`
  (реалізації на Firestore та в пам'яті для тестів);
- менеджери стану BLoC: `EventsBloc`, `EventFormBloc` (створення й редагування події зі станами
  Creating/Success/Error), `UploadCubit` (завантаження файлів);
- **Supabase Storage** (REST, пакет `http`): завантаження обкладинок подій та аватарів профілю
  (`image_picker`), політики — `supabase/storage_policies.sql`.

Попередні етапи: Лаба №5 — екрани, списки, BLoC і SharedPreferences; Лаба №4 — автентифікація
Firebase, профіль, Analytics і Sentry; Лаба №3 — інтерфейс без бізнес-логіки.

## Запуск

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=env.json
```

`env.json` не комітиться. Створіть його з шаблону `env.example.json`: DSN проєкту Sentry та
`SUPABASE_URL` / `SUPABASE_ANON_KEY` проєкту Supabase. Без Sentry застосунок працює (Sentry
вимкнено), а без ключів Supabase не працює лише завантаження файлів.

Правила Firestore: `firebase deploy --only firestore:rules` (або вставити `firestore.rules`
у Firebase Console → Firestore Database → Rules).

Конфігурація Firebase — `lib/firebase_options.dart` (згенеровано `flutterfire configure`).

## Перевірка

```bash
dart analyze
flutter test
```

`flutter analyze` у шляху з кирилицею може падати — `dart analyze` виконує ту саму перевірку.

## Структура

```
lib/
├── main.dart                 # ініціалізація Sentry і Firebase, запуск
├── app.dart                  # MaterialApp, тема, AuthGate, спостерігач Analytics
├── firebase_options.dart     # згенеровано FlutterFire CLI
├── core/
│   ├── config/               # AppConfig (SENTRY_DSN, SUPABASE_* з --dart-define)
│   ├── data/                 # MockData — стартові події з гостями й завданнями
│   ├── services/             # AnalyticsService, ErrorReporter (Sentry)
│   ├── storage/              # StorageRepository, SupabaseStorageRepository (REST)
│   ├── theme/                # кольори, відступи, тема
│   ├── utils/                # валідатори, форматування дат, SnackBar
│   └── widgets/              # перевикористовувані віджети
├── models/                   # AppUser, EventModel, GuestModel, TaskModel, DashboardStat
└── features/
    ├── auth/
    │   ├── bloc/             # LoginBloc, AuthSessionCubit
    │   ├── data/             # AuthRepository, FirebaseAuthRepository, AuthFailure
    │   ├── widgets/
    │   ├── auth_gate.dart    # вибір екрана за станом автентифікації
    │   ├── auth_screen.dart  # вхід і реєстрація
    │   └── forgot_password_screen.dart
    ├── shell/                # оболонка з навігацією
    ├── home/                 # дашборд
    ├── events/               # список, деталі, форма; bloc/ (EventsBloc, EventFormBloc), data/ (Firestore*), widgets/
    ├── media/                # UploadCubit, вибір зображення (image_picker)
    ├── guests/               # загальний список гостей
    ├── tasks/                # загальний список завдань
    ├── settings/             # SettingsCubit, SettingsRepository (SharedPreferences)
    └── profile/              # профіль, вибір фото, зміна пароля, налаштування; bloc/ (ProfileCubit)
test/
├── fakes/                    # FakeAuthRepository, FakeStorageRepository, buildTestApp
├── auth_flow_test.dart       # сценарії входу, реєстрації, профілю
├── events_bloc_test.dart     # завантаження та CRUD у EventsBloc
├── event_form_bloc_test.dart # створення/редагування події (стани Creating/Success/Error)
├── firestore_mapper_test.dart# модель ↔ документ Firestore
├── supabase_storage_test.dart# REST-завантаження (MockClient)
├── upload_cubit_test.dart    # UploadCubit
├── events_flow_test.dart     # списки, фільтр, гість, форма події (віджет-тести)
├── settings_test.dart        # SettingsCubit і SharedPreferences
├── validators_test.dart
└── widget_test.dart
```

## Залежності

`firebase_core`, `firebase_auth`, `firebase_analytics`, `sentry_flutter`,
`flutter_bloc`, `shared_preferences`, `flutter_localizations`, `cloud_firestore`, `http`,
`image_picker`.
