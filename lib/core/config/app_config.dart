/// Налаштування, що передаються під час збирання.
///
/// Значення беруться з `--dart-define-from-file=env.json`
/// (файл не комітиться, шаблон — `env.example.json`).
abstract final class AppConfig {
  /// Середовище виконання: `development` або `production`
  /// (`env/dev.json`, `env/prod.json`).
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// Назва застосунку для заголовка вкладки браузера (відрізняється за середовищами).
  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Eventory',
  );

  /// Чи виводити службові повідомлення в консоль (у dev — так, у prod — ні).
  static const bool enableLogging = bool.fromEnvironment('ENABLE_LOGGING');

  static AppEnvironment get environment => AppEnvironment.parse(appEnv);

  static bool get isDev => environment == AppEnvironment.development;

  /// DSN проєкту Sentry. Якщо порожній — Sentry вимкнено.
  static const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

  static bool get isSentryEnabled => sentryDsn.isNotEmpty;

  /// Адреса проєкту Supabase (Project Settings → API → Project URL).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Публічний ключ Supabase (anon / publishable). Він призначений для
  /// клієнтських застосунків, а права визначають політики Storage.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Назва bucket для зображень подій і аватарів.
  static const String supabaseBucket = String.fromEnvironment(
    'SUPABASE_BUCKET',
    defaultValue: 'eventory',
  );

  static bool get isStorageConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

/// Середовище, у якому запущено застосунок.
enum AppEnvironment {
  development,
  production;

  /// Розпізнає значення `APP_ENV`; невідоме значення вважається production,
  /// щоб помилка в конфігурації не вмикала dev-поведінку.
  static AppEnvironment parse(String value) {
    switch (value.trim().toLowerCase()) {
      case 'development':
      case 'dev':
        return AppEnvironment.development;
      default:
        return AppEnvironment.production;
    }
  }
}
