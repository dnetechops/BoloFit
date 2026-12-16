import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/field_errors.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../domain/health_profile.dart';
import 'health_profile_controller.dart';

Future<void> _sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => child,
    );

Future<void> showWeightSheet(BuildContext context) =>
    _sheet(context, const WeightSheet());

Future<void> showConsentSheet(BuildContext context, {bool vitals = false}) =>
    _sheet(context, ConsentSheet(vitals: vitals));

Future<void> showLabSheet(
  BuildContext context, {
  LabResult? existing,
  String? marker,
}) => _sheet(context, LabSheet(existing: existing, marker: marker));

/// Asks before deleting; true when confirmed.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  Key? confirmKey,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: confirmKey,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Spinner, server errors, close on success.
mixin _SheetState<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final form = GlobalKey<FormState>();
  bool saving = false;
  Object? error;

  HealthProfileActions get actions => ref.read(healthProfileActionsProvider);

  Future<void> submit(
    Future<void> Function() call, {
    bool validate = true,
  }) async {
    if (validate && !form.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await call();
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = e;
        });
      }
    }
  }

  Widget frame(String title, List<Widget> fields, {required Widget action}) {
    final banner = formErrorMessage(error);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              if (banner != null) FormErrorBanner(banner),
              ...fields,
              const SizedBox(height: 16),
              action,
            ],
          ),
        ),
      ),
    );
  }

  Widget saveButton(VoidCallback? onPressed, {String label = 'Save'}) =>
      FilledButton(
        key: const Key('health-save'),
        onPressed: saving ? null : onPressed,
        child: saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(label),
      );

  Future<void> pickDate(String current, ValueChanged<String> onPicked) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parseYmd(current),
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked != null) onPicked(ymd(picked));
  }

  Widget dateField(String label, String value, ValueChanged<String> onPicked) =>
      ListTile(
        key: const Key('health-date'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.event_outlined),
        title: Text(label),
        trailing: Text(longDate(value)),
        onTap: () => pickDate(value, (d) => setState(() => onPicked(d))),
      );
}

/// Add today's (or a past day's) weight. Same day replaces.
class WeightSheet extends ConsumerStatefulWidget {
  const WeightSheet({super.key});

  @override
  ConsumerState<WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends ConsumerState<WeightSheet>
    with _SheetState<WeightSheet> {
  final _value = TextEditingController();
  String _day = ymd(DateTime.now());

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(weightUnitProvider);
    return frame(
      'Add weight',
      [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                key: const Key('weight-value'),
                controller: _value,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Weight',
                  suffixText: unit.name,
                  errorText: serverFieldError(error, 'value'),
                ),
                validator: (v) => validateWeight(v, unit),
              ),
            ),
            const SizedBox(width: 12),
            SegmentedButton<WeightUnit>(
              key: const Key('weight-unit'),
              segments: const [
                ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
              ],
              selected: {unit},
              onSelectionChanged: (s) =>
                  ref.read(weightUnitProvider.notifier).set(s.first),
            ),
          ],
        ),
        const SizedBox(height: 8),
        dateField('Date', _day, (d) => _day = d),
      ],
      action: saveButton(
        () => submit(() => actions.addWeight(_value.text, unit, _day)),
      ),
    );
  }
}

/// Explicit consent for lab results (or vitals): two boxes, both required.
class ConsentSheet extends ConsumerStatefulWidget {
  const ConsentSheet({this.vitals = false, super.key});

  /// Vitals from Apple Health / Health Connect instead of lab results.
  final bool vitals;

  @override
  ConsumerState<ConsentSheet> createState() => _ConsentSheetState();
}

class _ConsentSheetState extends ConsumerState<ConsentSheet>
    with _SheetState<ConsentSheet> {
  bool _agree = false;
  bool _adult = false;

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium;
    final vitals = widget.vitals;
    final what = vitals ? 'vitals' : 'lab results';
    return frame(
      'Turn on $what',
      [
        Text(
          vitals
              ? 'Blood pressure, blood glucose, blood oxygen, breathing rate '
                    'and body temperature are sensitive health data. If you '
                    'turn this on:'
              : 'Lab results are sensitive health data. If you turn this on:',
          style: body,
        ),
        const SizedBox(height: 8),
        for (final line in vitals ? vitalsConsentPoints : labConsentPoints)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  '),
                Expanded(child: Text(line, style: body)),
              ],
            ),
          ),
        CheckboxListTile(
          key: const Key('consent-agree'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _agree,
          onChanged: (v) => setState(() => _agree = v ?? false),
          title: Text(
            'I agree to how my $what are used, as described here and in '
            'the Privacy Policy (section 5).',
          ),
        ),
        CheckboxListTile(
          key: const Key('consent-adult'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _adult,
          onChanged: (v) => setState(() => _adult = v ?? false),
          title: const Text('I am 18 or older.'),
        ),
      ],
      action: saveButton(
        label: 'Turn on',
        _agree && _adult
            ? () => submit(
                vitals ? actions.grantVitals : actions.grantConsent,
                validate: false,
              )
            : null,
      ),
    );
  }
}

/// What the consent sheet promises. Must match privacy.blade.php section 5.
const labConsentPoints = [
  'You type in values from your own reports. We store them as printed.',
  'We only compare a value with the range printed on your report. '
      "This isn't a diagnosis or medical advice.",
  'Only you can see them. They are not sent to our AI provider, never sold '
      'and never used for ads, insurance, credit or jobs.',
  'Turn it off any time: we erase all your lab results straight away.',
];

/// What the vitals consent sheet promises. Must match privacy.blade.php section 5.
const vitalsConsentPoints = [
  'We read them from Apple Health or Health Connect, only after you allow '
      'it there too. We never write to them.',
  "We show the raw values only. This isn't a diagnosis or medical advice.",
  'Only you can see them. They are not sent to our AI provider, never sold '
      'and never used for ads, insurance, credit or jobs.',
  'Turn it off any time: we erase all your vitals straight away.',
];

/// Add or edit one lab result.
class LabSheet extends ConsumerStatefulWidget {
  const LabSheet({this.existing, this.marker, super.key});

  final LabResult? existing;

  /// Pre-selected test when adding from a test's own screen.
  final String? marker;

  @override
  ConsumerState<LabSheet> createState() => _LabSheetState();
}

class _LabSheetState extends ConsumerState<LabSheet>
    with _SheetState<LabSheet> {
  late final LabResult? _e = widget.existing;
  late String? _marker = _e?.marker ?? widget.marker;
  late String? _unit = _e?.unit;
  late String _day = _e?.takenOn ?? ymd(DateTime.now());
  late final _value = TextEditingController(
    text: _e == null ? '' : fmtLab(_e.value),
  );
  late final _low = TextEditingController(
    text: _e?.refLow == null ? '' : fmtLab(_e!.refLow!),
  );
  late final _high = TextEditingController(
    text: _e?.refHigh == null ? '' : fmtLab(_e!.refHigh!),
  );
  late final _lab = TextEditingController(text: _e?.labName ?? '');
  late final _note = TextEditingController(text: _e?.note ?? '');

  @override
  void dispose() {
    for (final c in [_value, _low, _high, _lab, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(biomarkersProvider).value ?? const [];
    Biomarker? selected;
    for (final b in catalog) {
      if (b.key == _marker) selected = b;
    }
    final units = selected?.units ?? const <String>[];
    if (_unit == null || !units.contains(_unit)) {
      _unit = units.isEmpty ? null : units.first;
    }
    String? err(String f) => serverFieldError(error, f);

    return frame(
      _e == null ? 'Add lab result' : 'Edit lab result',
      [
        DropdownButtonFormField<String>(
          key: const Key('lab-marker'),
          initialValue: _marker,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Test',
            errorText: err('marker'),
          ),
          items: [
            for (final b in catalog)
              DropdownMenuItem(value: b.key, child: Text(b.name)),
          ],
          validator: (v) => v == null ? 'Pick the test' : null,
          onChanged: (v) => setState(() {
            _marker = v;
            _unit = null;
          }),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                key: const Key('lab-value'),
                controller: _value,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Result',
                  errorText: err('value'),
                ),
                validator: validateLabValue,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 130,
              child: DropdownButtonFormField<String>(
                key: ValueKey('lab-unit-$_marker'),
                initialValue: _unit,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Unit',
                  errorText: err('unit'),
                ),
                items: [
                  for (final u in units)
                    DropdownMenuItem(value: u, child: Text(u)),
                ],
                onChanged: (v) => setState(() => _unit = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          "Range printed on your report (optional)",
          style: Theme.of(context).textTheme.labelLarge,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                key: const Key('lab-low'),
                controller: _low,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'From',
                  errorText: err('ref_low'),
                ),
                validator: validateRangeBound,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                key: const Key('lab-high'),
                controller: _high,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'To',
                  errorText: err('ref_high'),
                ),
                validator: validateRangeBound,
              ),
            ),
          ],
        ),
        dateField('Test date', _day, (d) => _day = d),
        TextFormField(
          key: const Key('lab-name'),
          controller: _lab,
          maxLength: 100,
          decoration: InputDecoration(
            labelText: 'Lab (optional)',
            errorText: err('lab_name'),
          ),
        ),
        TextFormField(
          key: const Key('lab-note'),
          controller: _note,
          maxLength: 500,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Note (optional)',
            errorText: err('note'),
          ),
        ),
      ],
      action: saveButton(
        () => submit(
          () => actions.saveLab(
            LabInput(
              marker: _marker!,
              value: _value.text,
              unit: _unit!,
              takenOn: _day,
              refLow: _low.text,
              refHigh: _high.text,
              labName: _lab.text,
              note: _note.text,
            ),
            id: _e?.id,
          ),
        ),
      ),
    );
  }
}
