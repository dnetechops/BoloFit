import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_repository.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/clock.dart';
import '../../voice_log/domain/draft_validators.dart';
import '../data/health_profile_repository.dart';
import '../data/incoming_files.dart';
import '../data/report_scanner.dart';
import '../domain/food_sources.dart';
import '../domain/health_profile.dart';
import '../domain/report_parser.dart';
import '../domain/vitals.dart';
import '../../health_sync/presentation/health_sync_controller.dart';

/// The lab tests the app knows. Rarely changes: kept for the session.
final biomarkersProvider = FutureProvider<List<Biomarker>>(
  (ref) => ref.watch(healthProfileRepositoryProvider).biomarkers(),
  retry: (_, _) => null,
);

/// Foods containing the nutrient a test relates to. Same for every user.
final foodSourcesProvider = FutureProvider.autoDispose
    .family<FoodSources, String>(
      (ref, marker) =>
          ref.watch(healthProfileRepositoryProvider).foodSources(marker),
      retry: (_, _) => null,
    );

final healthConsentProvider = FutureProvider.autoDispose<HealthConsent>(
  (ref) => ref.watch(healthProfileRepositoryProvider).consent(),
  retry: (_, _) => null,
);

/// Newest first. Only read after consent is granted.
final labResultsProvider = FutureProvider.autoDispose<List<LabResult>>(
  (ref) => ref.watch(healthProfileRepositoryProvider).labResults(),
  retry: (_, _) => null,
);

/// A smart scale's body fat readings (Health sync), oldest first.
final bodyFatHistoryProvider =
    FutureProvider.autoDispose<List<BodyMeasurement>>(
      (ref) => ref.watch(healthProfileRepositoryProvider).bodyFat(),
    );

final vitalsConsentProvider = FutureProvider.autoDispose<HealthConsent>(
  (ref) =>
      ref.watch(healthProfileRepositoryProvider).consent(purpose: 'vitals'),
);

/// Newest first. Only read after vitals consent is granted.
final vitalsProvider = FutureProvider.autoDispose<List<VitalReading>>(
  (ref) => ref.watch(healthProfileRepositoryProvider).vitals(),
);

/// One kind over a period, newest first (the history screen).
final vitalHistoryProvider = FutureProvider.autoDispose
    .family<List<VitalReading>, (String, int)>(
      (ref, k) => ref
          .watch(healthProfileRepositoryProvider)
          .vitals(kind: k.$1, days: k.$2),
    );

final glucoseUnitProvider = Provider<GlucoseUnit>(
  (ref) =>
      GlucoseUnit.forCountry(PlatformDispatcher.instance.locale.countryCode),
);

/// The last year of weights, oldest first.
final weightHistoryProvider = FutureProvider.autoDispose<List<BodyMeasurement>>(
  (ref) => ref.watch(healthProfileRepositoryProvider).weights(),
  retry: (_, _) => null,
);

/// kg or lb for showing and entering weight. Defaults from the phone's region.
class WeightUnitController extends Notifier<WeightUnit> {
  @override
  WeightUnit build() =>
      WeightUnit.forCountry(PlatformDispatcher.instance.locale.countryCode);

  void set(WeightUnit unit) => state = unit;
}

final weightUnitProvider = NotifierProvider<WeightUnitController, WeightUnit>(
  WeightUnitController.new,
);

/// One lab result being added or edited. Strings straight from the form.
class LabInput {
  const LabInput({
    required this.marker,
    required this.value,
    required this.unit,
    required this.takenOn,
    this.refLow,
    this.refHigh,
    this.labName,
    this.note,
    this.source = 'manual',
  });

  final String marker;
  final String value;
  final String unit;
  final String takenOn;
  final String? refLow;
  final String? refHigh;
  final String? labName;
  final String? note;

  /// manual | scan (read from a report photo or PDF on the phone). Sent on create.
  final String source;

  Map<String, Object?> toJson() {
    String? text(String? s) => (s?.trim().isEmpty ?? true) ? null : s!.trim();
    return {
      'marker': marker,
      'value': parseNumber(value),
      'unit': unit,
      'taken_on': takenOn,
      'ref_low': parseNumber(refLow),
      'ref_high': parseNumber(refHigh),
      'lab_name': text(labName),
      'note': text(note),
      if (source != 'manual') 'source': source,
    };
  }
}

/// Every health-profile write. Throws ApiException; refreshes what changed.
class HealthProfileActions {
  HealthProfileActions(this._ref);

  final Ref _ref;

  HealthProfileRepository get _repo =>
      _ref.read(healthProfileRepositoryProvider);

  Future<void> grantConsent() async {
    await _repo.grantConsent();
    _ref.invalidate(healthConsentProvider);
    _ref.invalidate(labResultsProvider);
  }

  /// Erases every lab result.
  Future<void> withdrawConsent() async {
    await _repo.withdrawConsent();
    _ref.invalidate(healthConsentProvider);
    _ref.invalidate(labResultsProvider);
  }

  /// Vitals consent, then the OS permission for those types, then a sync.
  Future<void> grantVitals() async {
    await _repo.grantConsent(purpose: 'vitals');
    _ref.invalidate(vitalsConsentProvider);
    await _ref.read(healthSyncControllerProvider.notifier).enableVitals();
    _ref.invalidate(vitalsProvider);
  }

  /// Erases every vital reading and stops reading them on this phone.
  Future<void> withdrawVitals() async {
    await _repo.withdrawConsent(purpose: 'vitals');
    await _ref.read(healthSyncControllerProvider.notifier).disableVitals();
    _ref.invalidate(vitalsConsentProvider);
    _ref.invalidate(vitalsProvider);
  }

  Future<void> saveLab(LabInput input, {int? id}) async {
    await (id == null
        ? _repo.addLab(input.toJson())
        : _repo.updateLab(id, input.toJson()));
    _ref.invalidate(labResultsProvider);
  }

  /// Photo or PDF -> read on the phone -> values to check. Null if the user
  /// backed out. Throws [ScanUnavailableException] where the phone can't read
  /// text, [UnreadablePdfException] for a damaged PDF.
  Future<ReportScan?> scanReport(
    ScanSource source, {
    PasswordPrompt? askPassword,
  }) async {
    final lines = await _ref
        .read(reportScannerProvider)
        .scan(source, askPassword: askPassword);
    return _parse(lines);
  }

  /// A PDF opened in the app from elsewhere. The file is deleted after
  /// reading. Null if the user cancelled the password prompt.
  Future<ReportScan?> scanReportFile(
    String path, {
    PasswordPrompt? askPassword,
  }) async {
    final lines = await _ref
        .read(reportScannerProvider)
        .readPdf(path, askPassword: askPassword);
    return _parse(lines);
  }

  /// Deletes a received PDF the user didn't import.
  Future<void> discardReportFile(String path) =>
      _ref.read(incomingFilesProvider).discard(path);

  Future<ReportScan?> _parse(List<OcrLine>? lines) async {
    if (lines == null) return null;
    final catalog = await _ref.read(biomarkersProvider.future);
    return parseReport(
      rowsFromLines(lines),
      catalog,
      today: _ref.read(clockProvider)(),
      monthFirst: PlatformDispatcher.instance.locale.countryCode == 'US',
    );
  }

  Future<void> deleteLab(int id) async {
    await _repo.deleteLab(id);
    _ref.invalidate(labResultsProvider);
  }

  Future<void> addWeight(String value, WeightUnit unit, String day) async {
    await _repo.addWeight(parseNumber(value)!, unit.name, day);
    await _afterWeight();
  }

  Future<void> deleteWeight(int id) async {
    await _repo.deleteMeasurement(id);
    await _afterWeight();
  }

  /// The newest weight is also the profile weight: refresh the cached user.
  Future<void> _afterWeight() async {
    _ref.invalidate(weightHistoryProvider);
    try {
      final me = await _ref.read(authRepositoryProvider).me();
      await _ref.read(sessionProvider.notifier).updateUser(me);
    } on Object {
      // The profile catches up on the next app start.
    }
  }
}

final healthProfileActionsProvider = Provider<HealthProfileActions>(
  HealthProfileActions.new,
);
