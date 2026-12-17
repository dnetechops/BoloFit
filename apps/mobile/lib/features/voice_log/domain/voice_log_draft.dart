/// The confirmation-card model: a parsed voice/text log the user can edit
/// before saving. Mirrors `VoiceLog` / `Draft` in packages/contracts/openapi.yaml.
library;

/// Calories for one food item, as far as the app knows before saving.
enum KcalStatus {
  /// Matched in the food DB. Still an estimate (household serving sizes).
  estimated,

  /// Not in the food DB. Never guessed: counts as 0 and the meal is flagged.
  notFound,

  /// The user's own number for this food (My foods, M26).
  own,

  /// Name or unit edited, or item added: the server recomputes on save.
  onSave,
}

/// A close known food the server offers for an unmatched item ("Did you
/// mean biryani?"). Applied only if the user taps it.
class FoodSuggestion {
  const FoodSuggestion({required this.name, this.kcalPerQty});

  final String name;

  /// kcal for qty = 1. Null when the food has no calories for this unit.
  final double? kcalPerQty;
}

class FoodItemDraft {
  const FoodItemDraft({
    required this.name,
    this.qty,
    this.unit,
    this.kcalPerQty,
    this.status = KcalStatus.onSave,
    this.suggestion,
    this.revision = 0,
  });

  factory FoodItemDraft.fromJson(Map<String, dynamic> json) {
    final qty = (json['qty'] as num?)?.toDouble();
    final kcal = (json['kcal'] as num?)?.toDouble();
    final source = json['kcal_source'];
    final matched = (source == 'db' || source == 'own') && kcal != null;
    final s = json['suggestion'] as Map<String, dynamic>?;
    final sKcal = (s?['kcal'] as num?)?.toDouble();
    return FoodItemDraft(
      name: json['name'] as String,
      qty: qty,
      unit: json['unit'] as String?,
      // FoodMatcher's kcal is linear in qty (null qty = 1 serving).
      kcalPerQty: matched ? kcal / (qty ?? 1) : null,
      status: !matched
          ? KcalStatus.notFound
          : source == 'own'
          ? KcalStatus.own
          : KcalStatus.estimated,
      suggestion: matched || s == null
          ? null
          : FoodSuggestion(
              name: s['name'] as String,
              kcalPerQty: sKcal == null ? null : sKcal / (qty ?? 1),
            ),
    );
  }

  final String name;
  final double? qty;
  final String? unit;

  /// kcal for qty = 1, from the server match. Null when unknown.
  final double? kcalPerQty;
  final KcalStatus status;

  /// "Did you mean ...?" for an unmatched item; dropped once the user edits
  /// the name or unit.
  final FoodSuggestion? suggestion;

  /// Bumped when the app changes the name itself (a tapped suggestion), so
  /// the name field shows the new text.
  final int revision;

  /// Live kcal for the card. Null = unknown.
  double? get kcal => kcalPerQty == null ? null : kcalPerQty! * (qty ?? 1);

  /// Quantity edits keep the match; name/unit edits invalidate it.
  FoodItemDraft withQty(double? qty) => FoodItemDraft(
    name: name,
    qty: qty,
    unit: unit,
    kcalPerQty: kcalPerQty,
    status: status,
    suggestion: suggestion,
    revision: revision,
  );

  FoodItemDraft withName(String name) => name.trim() == this.name
      ? this
      : FoodItemDraft(
          name: name.trim(),
          qty: qty,
          unit: unit,
          revision: revision,
        );

  FoodItemDraft withUnit(String? unit) {
    final u = (unit == null || unit.trim().isEmpty) ? null : unit.trim();
    return u == this.unit
        ? this
        : FoodItemDraft(name: name, qty: qty, unit: u, revision: revision);
  }

  /// The user tapped "Did you mean ...?": rename to the known food. The
  /// server still recomputes calories on save.
  FoodItemDraft acceptSuggestion() {
    final s = suggestion;
    if (s == null) return this;
    return FoodItemDraft(
      name: s.name,
      qty: qty,
      unit: unit,
      kcalPerQty: s.kcalPerQty,
      status: s.kcalPerQty == null ? KcalStatus.onSave : KcalStatus.estimated,
      revision: revision + 1,
    );
  }

  /// The user added calories for this food: show them now. The server
  /// recomputes on save.
  FoodItemDraft withOwnKcal(double kcalPerQty) => FoodItemDraft(
    name: name,
    qty: qty,
    unit: unit,
    kcalPerQty: kcalPerQty,
    status: KcalStatus.own,
    revision: revision,
  );

  Map<String, dynamic> toJson() => {'name': name, 'qty': qty, 'unit': unit};
}

/// Fields every entry type has. [id] is local only (stable widget keys).
sealed class DraftEntry {
  const DraftEntry({required this.id, this.loggedAt, this.note});

  final int id;

  /// Local time as sent by the parser: "YYYY-MM-DDTHH:MM". Null = now.
  final String? loggedAt;
  final String? note;

  String get type;

  /// Full strict-mode shape (voice-log.schema.json): unused fields are null.
  Map<String, dynamic> toJson() => {
    'type': type,
    'logged_at': loggedAt,
    'meal_slot': null,
    'food_items': <Object>[],
    'exercise_name': null,
    'duration_min': null,
    'distance_km': null,
    'sets': null,
    'reps': null,
    'weight_kg': null,
    'water_ml': null,
    'sleep_hours': null,
    'note': note,
    ..._fields(),
  };

  Map<String, dynamic> _fields();

  static DraftEntry? fromJson(int id, Map<String, dynamic> j) {
    final at = j['logged_at'] as String?;
    final note = j['note'] as String?;
    double? n(String k) => (j[k] as num?)?.toDouble();
    return switch (j['type']) {
      'meal' => MealDraft(
        id: id,
        loggedAt: at,
        note: note,
        slot: j['meal_slot'] as String? ?? 'snack',
        items: [
          for (final i in (j['food_items'] as List? ?? const []))
            FoodItemDraft.fromJson(i as Map<String, dynamic>),
        ],
      ),
      'exercise' => ExerciseDraft(
        id: id,
        loggedAt: at,
        note: note,
        name: j['exercise_name'] as String? ?? '',
        durationMin: n('duration_min'),
        distanceKm: n('distance_km'),
        sets: (j['sets'] as num?)?.toInt(),
        reps: (j['reps'] as num?)?.toInt(),
        weightKg: n('weight_kg'),
      ),
      'water' => WaterDraft(
        id: id,
        loggedAt: at,
        note: note,
        ml: n('water_ml'),
      ),
      'sleep' => SleepDraft(
        id: id,
        loggedAt: at,
        note: note,
        hours: n('sleep_hours'),
      ),
      _ => null,
    };
  }
}

const mealSlots = ['breakfast', 'lunch', 'dinner', 'snack'];

class MealDraft extends DraftEntry {
  const MealDraft({
    required super.id,
    required this.slot,
    required this.items,
    super.loggedAt,
    super.note,
  });

  final String slot;
  final List<FoodItemDraft> items;

  @override
  String get type => 'meal';

  /// Sum of known item kcal.
  double get kcalKnown => items.fold(0, (sum, i) => sum + (i.kcal ?? 0));

  /// True if any item's calories are unknown or pending.
  bool get kcalIncomplete => items.any((i) => i.kcal == null);

  MealDraft copyWith({String? slot, List<FoodItemDraft>? items}) => MealDraft(
    id: id,
    loggedAt: loggedAt,
    note: note,
    slot: slot ?? this.slot,
    items: items ?? this.items,
  );

  @override
  Map<String, dynamic> _fields() => {
    'meal_slot': slot,
    'food_items': [for (final i in items) i.toJson()],
  };
}

class ExerciseDraft extends DraftEntry {
  const ExerciseDraft({
    required super.id,
    required this.name,
    this.durationMin,
    this.distanceKm,
    this.sets,
    this.reps,
    this.weightKg,
    super.loggedAt,
    super.note,
  });

  final String name;
  final double? durationMin;
  final double? distanceKm;
  final int? sets;
  final int? reps;
  final double? weightKg;

  @override
  String get type => 'exercise';

  ExerciseDraft copyWith({
    String? name,
    double? Function()? durationMin,
    double? Function()? distanceKm,
    int? Function()? sets,
    int? Function()? reps,
    double? Function()? weightKg,
  }) => ExerciseDraft(
    id: id,
    loggedAt: loggedAt,
    note: note,
    name: name ?? this.name,
    durationMin: durationMin == null ? this.durationMin : durationMin(),
    distanceKm: distanceKm == null ? this.distanceKm : distanceKm(),
    sets: sets == null ? this.sets : sets(),
    reps: reps == null ? this.reps : reps(),
    weightKg: weightKg == null ? this.weightKg : weightKg(),
  );

  @override
  Map<String, dynamic> _fields() => {
    'exercise_name': name.trim(),
    'duration_min': durationMin,
    'distance_km': distanceKm,
    'sets': sets,
    'reps': reps,
    'weight_kg': weightKg,
  };
}

class WaterDraft extends DraftEntry {
  const WaterDraft({required super.id, this.ml, super.loggedAt, super.note});

  final double? ml;

  @override
  String get type => 'water';

  WaterDraft withMl(double? ml) =>
      WaterDraft(id: id, loggedAt: loggedAt, note: note, ml: ml);

  @override
  Map<String, dynamic> _fields() => {'water_ml': ml};
}

class SleepDraft extends DraftEntry {
  const SleepDraft({required super.id, this.hours, super.loggedAt, super.note});

  final double? hours;

  @override
  String get type => 'sleep';

  SleepDraft withHours(double? hours) =>
      SleepDraft(id: id, loggedAt: loggedAt, note: note, hours: hours);

  @override
  Map<String, dynamic> _fields() => {'sleep_hours': hours};
}

class ScheduleChangeDraft {
  const ScheduleChangeDraft({
    required this.action,
    required this.type,
    required this.label,
    this.time,
    this.days = const [],
    this.enabled = true,
  });

  factory ScheduleChangeDraft.fromJson(Map<String, dynamic> j) =>
      ScheduleChangeDraft(
        action: j['action'] as String,
        type: j['type'] as String,
        label: j['label'] as String,
        time: j['time'] as String?,
        days: [for (final d in (j['days'] as List? ?? const [])) d as String],
      );

  final String action;
  final String type;
  final String label;
  final String? time;
  final List<String> days;

  /// Toggle on the card. Disabled changes are not sent on confirm.
  final bool enabled;

  ScheduleChangeDraft withEnabled(bool enabled) => ScheduleChangeDraft(
    action: action,
    type: type,
    label: label,
    time: time,
    days: days,
    enabled: enabled,
  );

  /// "Update Gym: 07:00, Mon Wed Fri"
  String get summary {
    final verb = switch (action) {
      'add' => 'Add',
      'update' => 'Change',
      _ => 'Stop',
    };
    final when = [
      ?time,
      if (days.length == 7)
        'every day'
      else if (days.isNotEmpty)
        days.map((d) => d[0].toUpperCase() + d.substring(1)).join(' '),
    ].join(', ');
    return when.isEmpty || action == 'remove'
        ? '$verb $label reminder'
        : '$verb $label reminder: $when';
  }

  Map<String, dynamic> toJson() => {
    'action': action,
    'type': type,
    'label': label,
    'time': time,
    'days': days,
  };
}

class VoiceLogDraft {
  const VoiceLogDraft({
    required this.id,
    required this.transcript,
    required this.entries,
    required this.scheduleChanges,
    required this.unclear,
  });

  factory VoiceLogDraft.fromJson(Map<String, dynamic> json) {
    final draft = json['draft'] as Map<String, dynamic>? ?? const {};
    final raw = draft['entries'] as List? ?? const [];
    return VoiceLogDraft(
      id: json['id'] as int,
      transcript: json['transcript'] as String? ?? '',
      entries: [
        for (var i = 0; i < raw.length; i++)
          ?DraftEntry.fromJson(i, raw[i] as Map<String, dynamic>),
      ],
      scheduleChanges: [
        for (final c in (draft['schedule_changes'] as List? ?? const []))
          ScheduleChangeDraft.fromJson(c as Map<String, dynamic>),
      ],
      unclear: [
        for (final q in (draft['unclear'] as List? ?? const [])) q as String,
      ],
    );
  }

  final int id;
  final String transcript;
  final List<DraftEntry> entries;
  final List<ScheduleChangeDraft> scheduleChanges;
  final List<String> unclear;

  bool get isEmpty => entries.isEmpty && !scheduleChanges.any((c) => c.enabled);

  /// Next free local id for an added entry.
  int get nextId => entries.fold(-1, (m, e) => e.id > m ? e.id : m) + 1;

  VoiceLogDraft copyWith({
    List<DraftEntry>? entries,
    List<ScheduleChangeDraft>? scheduleChanges,
  }) => VoiceLogDraft(
    id: id,
    transcript: transcript,
    entries: entries ?? this.entries,
    scheduleChanges: scheduleChanges ?? this.scheduleChanges,
    unclear: unclear,
  );

  /// Body for POST /voice-logs/{id}/confirm.
  Map<String, dynamic> toConfirmJson() => {
    'draft': {
      'entries': [for (final e in entries) e.toJson()],
      'schedule_changes': [
        for (final c in scheduleChanges)
          if (c.enabled) c.toJson(),
      ],
      'unclear': unclear,
    },
  };
}
