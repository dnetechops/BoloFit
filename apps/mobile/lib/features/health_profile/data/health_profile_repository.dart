import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/food_sources.dart';
import '../domain/health_profile.dart';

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

  Future<HealthConsent> consent() async => HealthConsent.fromJson(
    (await _api.getJson('/health-profile/consent'))['data']
        as Map<String, dynamic>,
  );

  Future<void> grantConsent() => _api.postJson(
    '/health-profile/consent',
    data: {'accept': true, 'adult': true},
  );

  /// Erases every lab result on the server.
  Future<void> withdrawConsent() => _api.deleteJson('/health-profile/consent');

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
