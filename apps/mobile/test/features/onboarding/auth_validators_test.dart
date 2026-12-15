import 'package:bolofit/core/config/timezones.dart';
import 'package:bolofit/features/onboarding/domain/auth_validators.dart';
import 'package:bolofit/features/profile/domain/profile_validators.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('auth validators', () {
    expect(AuthValidators.email(''), isNotNull);
    expect(AuthValidators.email('nope'), isNotNull);
    expect(AuthValidators.email(' a@b.co '), isNull);
    expect(AuthValidators.newPassword('short'), isNotNull);
    expect(AuthValidators.newPassword('12345678'), isNull);
    expect(AuthValidators.name('  '), isNotNull);
    expect(AuthValidators.name('Asha'), isNull);
  });

  test('profile validators mirror the API ranges', () {
    expect(ProfileValidators.height(''), isNull);
    expect(ProfileValidators.height('10'), isNotNull);
    expect(ProfileValidators.height('165.5'), isNull);
    expect(ProfileValidators.weight('abc'), isNotNull);
    expect(ProfileValidators.waterGoal(''), isNotNull);
    expect(ProfileValidators.waterGoal('100'), isNotNull);
    expect(ProfileValidators.waterGoal('2500'), isNull);
    expect(ProfileValidators.stepGoal('8000.5'), isNotNull);
    expect(
      ProfileValidators.timezone({'Asia/Kolkata'})('Asia/Kolkata'),
      isNull,
    );
    expect(
      ProfileValidators.timezone({'Asia/Kolkata'})('Mars/Base'),
      isNotNull,
    );
  });

  test('timezone list accepts what devices report (UTC, legacy aliases)', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final validate = ProfileValidators.timezone(
      container.read(timezoneNamesProvider).toSet(),
    );

    for (final zone in [
      'UTC',
      'Asia/Kolkata',
      'Asia/Calcutta',
      'America/New_York',
    ]) {
      expect(validate(zone), isNull, reason: zone);
    }
  });
}
