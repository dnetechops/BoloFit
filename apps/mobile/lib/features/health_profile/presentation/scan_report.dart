import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/field_errors.dart';
import '../../../core/config/clock.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../data/report_scanner.dart';
import '../domain/health_profile.dart';
import '../domain/report_parser.dart';
import 'health_profile_controller.dart';
import 'health_sheets.dart';
import '../../../app/brand_icons.g.dart';

/// Lab results -> Scan: camera, photo or PDF, read on the phone, then the
/// review screen. Nothing is saved until the user checks it there.
Future<void> startReportScan(BuildContext context, WidgetRef ref) async {
  final source = await showModalBottomSheet<ScanSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => const _SourceSheet(),
  );
  if (source == null || !context.mounted) return;

  await _readAndReview(
    context,
    (ask) => ref
        .read(healthProfileActionsProvider)
        .scanReport(source, askPassword: ask),
  );
}

/// A lab PDF opened in the app from email, WhatsApp or Files. Lab results
/// need consent first; if the user doesn't give it, the file is deleted
/// unread.
Future<void> importReceivedReport(
  BuildContext context,
  WidgetRef ref,
  String path,
) async {
  final actions = ref.read(healthProfileActionsProvider);
  final messenger = ScaffoldMessenger.of(context);
  var granted = false;
  try {
    granted = (await ref.read(healthConsentProvider.future)).granted;
    if (!granted && context.mounted) {
      await showConsentSheet(context);
      granted = (await ref.read(healthConsentProvider.future)).granted;
    }
  } on ApiException {
    granted = false;
  }
  if (!granted || !context.mounted) {
    await actions.discardReportFile(path);
    messenger.showSnackBar(
      const SnackBar(content: Text('Turn on lab results to import a report.')),
    );
    return;
  }
  await _readAndReview(
    context,
    (ask) => actions.scanReportFile(path, askPassword: ask),
  );
}

/// Reads the report, then opens the check screen. Errors become snackbars.
Future<void> _readAndReview(
  BuildContext context,
  Future<ReportScan?> Function(PasswordPrompt ask) read,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final scan = await read(
      ({required bool wrong}) => askPdfPassword(context, wrong: wrong),
    );
    if (scan == null || !context.mounted) return;
    final next = await context.push<String>(Routes.scan, extra: scan);
    if (next == 'manual' && context.mounted) await showLabSheet(context);
  } on ScanUnavailableException {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          "Scanning isn't available on this device. Add results by hand.",
        ),
      ),
    );
  } on UnreadablePdfException {
    messenger.showSnackBar(
      const SnackBar(
        content: Text("Couldn't open that PDF. Try a photo or screenshot."),
      ),
    );
  } on PlatformException {
    // Camera, photo or file access refused in Settings.
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          "Couldn't open the camera or photos. Check access in Settings.",
        ),
      ),
    );
  } on ApiException {
    messenger.showSnackBar(
      const SnackBar(content: Text("Couldn't load the list of tests.")),
    );
  }
}

/// Many labs lock their PDFs (often with a name or date of birth). The
/// password is only used to open the file on the phone and is never stored.
Future<String?> askPdfPassword(BuildContext context, {required bool wrong}) =>
    context.mounted
    ? showDialog<String>(
        context: context,
        builder: (_) => _PasswordDialog(wrong: wrong),
      )
    : Future.value();

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.wrong});

  final bool wrong;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('This PDF has a password'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your lab usually sends it with the report. It is only used to '
            'open the file on your phone and is never saved.',
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('pdf-password'),
            controller: _controller,
            obscureText: true,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              errorText: widget.wrong ? 'Wrong password. Try again.' : null,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('pdf-password-open'),
        onPressed: _submit,
        child: const Text('Open'),
      ),
    ],
  );
}

class _SourceSheet extends StatelessWidget {
  const _SourceSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            'Scan a lab report',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        ListTile(
          key: const Key('scan-camera'),
          leading: const Icon(Icons.photo_camera_outlined),
          title: const Text('Take a photo'),
          onTap: () => Navigator.pop(context, ScanSource.camera),
        ),
        ListTile(
          key: const Key('scan-photos'),
          leading: const Icon(Icons.photo_library_outlined),
          title: const Text('Choose a photo or screenshot'),
          onTap: () => Navigator.pop(context, ScanSource.photos),
        ),
        ListTile(
          key: const Key('scan-pdf'),
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: const Text('Choose a PDF report'),
          subtitle: const Text('From your email, Files or the lab app'),
          onTap: () => Navigator.pop(context, ScanSource.pdf),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Text(
            'Read on your phone. The photo or PDF is never uploaded and is '
            'deleted right after reading. Only the values you save are stored.',
            key: Key('scan-privacy'),
          ),
        ),
      ],
    ),
  );
}

/// One scanned value while the user checks it.
class _Row {
  _Row(this.v)
    : value = TextEditingController(text: fmtLab(v.value)),
      low = TextEditingController(
        text: v.refLow == null ? '' : fmtLab(v.refLow!),
      ),
      high = TextEditingController(
        text: v.refHigh == null ? '' : fmtLab(v.refHigh!),
      ),
      unit = v.unit;

  final ScannedValue v;
  final TextEditingController value;
  final TextEditingController low;
  final TextEditingController high;
  String? unit;
  bool include = true;
  Object? error;

  void dispose() {
    value.dispose();
    low.dispose();
    high.dispose();
  }
}

class ScanReviewScreen extends ConsumerStatefulWidget {
  const ScanReviewScreen({required this.scan, super.key});

  final ReportScan scan;

  @override
  ConsumerState<ScanReviewScreen> createState() => _ScanReviewScreenState();
}

class _ScanReviewScreenState extends ConsumerState<ScanReviewScreen> {
  final _form = GlobalKey<FormState>();
  late final _rows = [for (final v in widget.scan.values) _Row(v)];
  late String _day = widget.scan.takenOn ?? ymd(ref.read(clockProvider)());
  final _lab = TextEditingController();
  bool _saving = false;
  int _saved = 0;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    _lab.dispose();
    super.dispose();
  }

  int get _count => _rows.where((r) => r.include).length;

  Future<void> _pickDate() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: parseYmd(_day),
      firstDate: DateTime(1990),
      lastDate: now,
    );
    if (picked != null) setState(() => _day = ymd(picked));
  }

  /// Saves the ticked rows in order. A saved row leaves the list, so a retry
  /// after an error never saves anything twice.
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final actions = ref.read(healthProfileActionsProvider);
    for (final r in [..._rows.where((r) => r.include)]) {
      try {
        await actions.saveLab(
          LabInput(
            marker: r.v.marker,
            value: r.value.text,
            unit: r.unit!,
            takenOn: _day,
            refLow: r.low.text,
            refHigh: r.high.text,
            labName: _lab.text,
            source: 'scan',
          ),
        );
        if (!mounted) return;
        setState(() {
          _saved++;
          _rows.remove(r);
          r.dispose();
        });
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() {
          r.error = e;
          _saving = false;
        });
        return;
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved $_saved result${_saved == 1 ? '' : 's'}')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(biomarkersProvider).value ?? const [];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Check scanned results')),
      body: _rows.isEmpty && _saved == 0
          ? _Empty(readText: widget.scan.rowCount > 0)
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                children: [
                  Card(
                    key: const Key('scan-check-note'),
                    color: theme.colorScheme.secondaryContainer,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'Check every value against your report. Scanning '
                        'can misread. Fix or untick anything that is wrong.',
                      ),
                    ),
                  ),
                  ListTile(
                    key: const Key('scan-date'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: const Text('Test date'),
                    subtitle: Text(
                      widget.scan.takenOn == null
                          ? 'Not found on the report. Set it.'
                          : 'From the report',
                    ),
                    trailing: Text(longDate(_day)),
                    onTap: _pickDate,
                  ),
                  TextField(
                    key: const Key('scan-lab'),
                    controller: _lab,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Lab (optional)',
                    ),
                  ),
                  for (final r in _rows)
                    _RowCard(
                      key: Key('scan-row-${r.v.marker}'),
                      row: r,
                      name: markerName(r.v.marker, catalog),
                      units: _unitsFor(r.v.marker, catalog),
                      onChanged: () => setState(() {}),
                    ),
                ],
              ),
            ),
      bottomNavigationBar: _rows.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  key: const Key('scan-save'),
                  onPressed: _saving || _count == 0 ? null : _save,
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _count == 0
                              ? 'Nothing selected'
                              : 'Save $_count result${_count == 1 ? '' : 's'}',
                        ),
                ),
              ),
            ),
    );
  }

  static List<String> _unitsFor(String marker, List<Biomarker> catalog) {
    for (final b in catalog) {
      if (b.key == marker) return b.units;
    }
    return const [];
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({
    required this.row,
    required this.name,
    required this.units,
    required this.onChanged,
    super.key,
  });

  final _Row row;
  final String name;
  final List<String> units;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final r = row;
    final m = r.v.marker;
    final theme = Theme.of(context);
    final banner = formErrorMessage(r.error);
    String? err(String f) => serverFieldError(r.error, f);
    String? check(String? Function(String?) v, String? s) =>
        r.include ? v(s) : null;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CheckboxListTile(
              key: Key('scan-include-$m'),
              value: r.include,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(name, style: theme.textTheme.titleMedium),
              subtitle: Text(
                'Read: ${r.v.row}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              onChanged: (v) {
                r.include = v ?? false;
                onChanged();
              },
            ),
            if (r.include) ...[
              if (banner != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: FormErrorBanner(banner),
                ),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: Key('scan-value-$m'),
                        controller: r.value,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Result',
                          errorText: err('value'),
                        ),
                        validator: (s) => check(validateLabValue, s),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 116,
                      child: DropdownButtonFormField<String>(
                        key: Key('scan-unit-$m'),
                        initialValue: r.unit,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Unit',
                          errorText: err('unit'),
                        ),
                        items: [
                          for (final u in units)
                            DropdownMenuItem(value: u, child: Text(u)),
                        ],
                        validator: (u) =>
                            r.include && u == null ? 'Pick the unit' : null,
                        onChanged: (u) {
                          r.unit = u;
                          onChanged();
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: Key('scan-low-$m'),
                        controller: r.low,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Range from',
                          errorText: err('ref_low'),
                        ),
                        validator: (s) => check(validateRangeBound, s),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        key: Key('scan-high-$m'),
                        controller: r.high,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Range to',
                          errorText: err('ref_high'),
                        ),
                        validator: (s) => check(validateRangeBound, s),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.readText});

  final bool readText;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        key: const Key('scan-empty'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(BrandIcons.reportScan, size: 48),
          const SizedBox(height: 12),
          Text(
            readText
                ? "Couldn't find any tests we track in this report."
                : "Couldn't read any text in this report.",
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Try a sharp, flat photo in good light with the results table '
            'filling the frame. Or add results by hand.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            key: const Key('scan-add-manually'),
            onPressed: () => context.pop('manual'),
            child: const Text('Add by hand'),
          ),
        ],
      ),
    ),
  );
}
