import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/schedule.dart';

class ScheduleRepository {
  const ScheduleRepository(this._api);

  final ApiClient _api;

  Future<List<Schedule>> list() async => [
    for (final s in (await _api.getJson('/schedules'))['data'] as List)
      Schedule.fromJson(s as Map<String, dynamic>),
  ];

  Future<Schedule> create(ScheduleInput input) async => Schedule.fromJson(
    (await _api.postJson('/schedules', data: input.toJson()))['data']
        as Map<String, dynamic>,
  );

  Future<Schedule> update(int id, Map<String, dynamic> changes) async =>
      Schedule.fromJson(
        (await _api.patchJson('/schedules/$id', data: changes))['data']
            as Map<String, dynamic>,
      );

  Future<void> delete(int id) => _api.deleteJson('/schedules/$id');
}

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepository(ref.watch(apiClientProvider)),
);
