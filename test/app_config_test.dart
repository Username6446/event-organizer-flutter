import 'package:flutter_test/flutter_test.dart';

import 'package:event_organizer/core/config/app_config.dart';

void main() {
  group('AppEnvironment.parse', () {
    test('розпізнає development та скорочення dev', () {
      expect(AppEnvironment.parse('development'), AppEnvironment.development);
      expect(AppEnvironment.parse(' DEV '), AppEnvironment.development);
    });

    test('production та невідомі значення дають production', () {
      expect(AppEnvironment.parse('production'), AppEnvironment.production);
      expect(AppEnvironment.parse(''), AppEnvironment.production);
      expect(AppEnvironment.parse('staging?'), AppEnvironment.production);
    });
  });

  test('без --dart-define застосунок працює у середовищі development', () {
    expect(AppConfig.environment, AppEnvironment.development);
    expect(AppConfig.isDev, isTrue);
    expect(AppConfig.appName, 'Eventory');
    expect(AppConfig.enableLogging, isFalse);
  });
}
