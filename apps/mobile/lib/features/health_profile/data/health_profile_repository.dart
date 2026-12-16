import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/food_sources.dart';
import '../domain/health_profile.dart';
import '../domain/vitals.dart';

/// Weight history, lab results and the consent lab results need.
class HealthProfileRepository {
  const HealthProfileRepository(this._api);

  final ApiClient _api;

  List<Map<String, dynamic>> _list(Map<String, dynamic> body) => [
    for (final e in body['data'] as List) e as Map<String, dynamic>,
  ];

  Future<List<Biomarker>> biomarkers() async => [
    for (final j in _list(await _api.getJson('/biomarkers')))
      Biomarker.fromJson(j),
  ];

  Future<FoodSources> foodSources(String marker) async => FoodSources.fromJson(
    (await _api.getJson('/biomarkers/$marker/foods'))['data']
        as Map<String, dynamic>,
  );

  /// [purpose]: `lab_results` or `vitals` (each has its own consent).
  Future<HealthConsent> consent({String purpose = 'lab_results'}) async =>
      HealthConsent.fromJson(
        (await _api.getJson(
              '/health-profile/consent',
              query: {'purpose': purpose},
            ))['data']
            as Map<String, dynamic>,
      );

  Future<void> grantConsent({String purpose = 'lab_results'}) => _api.postJson(
    '/health-profile/consent',
    data: {'accept': true, 'adult': true, 'purpose': purpose},
  );

  /// Erases every lab result (or vital reading) on the server.
  Future<void> withdrawConsent({String purpose = 'lab_results'}) =>
      _api.deleteJson('/health-profile/consent', data: {'purpose': purpose});

  /// Newest first, last [days] days. 403 without vitals consent.
  Future<List<VitalReading>> vitals({String? kind, int days = 90}) async => [
    for (final j in _list(
      await _api.getJson('/vitals', query: {'days': days, 'kind': ?kind}),
    ))
      VitalReading.fromJson(j),
  ];

  /// Newest first.
  Future<List<LabResult>> labResults() async => [
    for (final j in _list(await _api.getJson('/lab-results')))
      LabResult.fromJson(j),
  ];

  Future<void> addLab(Map<String, Object?> body) =>
      _api.postJson('/lab-results', data: body);

  Future<void> updateLab(int id, Map<String, Object?> body) =>
      _api.patchJson('/lab-results/$id', data: body);

  Future<void> deleteLab(int id) => _api.deleteJson('/lab-results/$id');

  /// Oldest first.
  Future<List<BodyMeasurement>> weights({int days = 365}) =>
      _measurements('weight', days);

  /// Only from a smart scale, via Health sync.
  Future<List<BodyMeasurement>> bodyFat({int days = 365}) =>
      _measurements('body_fat', days);

  Future<List<BodyMeasurement>> _measurements(String kind, int days) async => [
    for (final j in _list(
      await _api.getJson(
        '/body-measurements',
        query: {'kind': kind, 'days': days},
      ),
    ))
      BodyMeasurement.fromJson(j),
  ];

  /// [unit] is kg or lb; the API stores kg. Same day replaces.
  Future<void> addWeight(double value, String unit, String measuredOn) =>
      _api.postJson(
        '/body-measurements',
        data: {
          'kind': 'weight',
          'value': value,
          'unit': unit,
          'measured_on': measuredOn,
        },
      );

  Future<void> deleteMeasurement(int id) =>
      _api.deleteJson('/body-measurements/$id');
}

final healthProfileRepositoryProvider = Provider<HealthProfileRepository>(
  (ref) => HealthProfileRepository(ref.watch(apiClientProvider)),
);
