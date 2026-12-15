import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/field_errors.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../domain/schedule.dart';
import 'schedule_controller.dart';

/// Add (no [existing]) or edit a schedule in a bottom sheet.
Future<void> showScheduleEditor(BuildContext context, {Schedule? existing}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ScheduleEditor(existing: existing),
    );

class ScheduleEditor extends ConsumerStatefulWidget {
  const ScheduleEditor({this.existing, super.key});

  final Schedule? existing;

  @override
  ConsumerState<ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends ConsumerState<ScheduleEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _label;
  late String _type;
  late int _hour;
  late int _minute;
  late Set<String> _days;
  bool _labelEdited = false;
  bool _saving = false;
  Object? _error;
  String? _daysError;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _type = s?.type ?? 'meal';
    _label = TextEditingController(text: s?.label ?? typeLabel(_type));
    _labelEdited = s != null;
    final (h, m) = s?.time != null
        ? (s!.hour, s.minute)
        : defaultTimeFor(_type);
    _hour = h;
    _minute = m;
    _days = {...?s?.days};
    if (_days.isEmpty) _days = {...weekdays};
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  void _setType(String type) => setState(() {
    _type = type;
    if (!_labelEdited) _label.text = typeLabel(type);
    if (!_isEdit) {
      final (h, m) = defaultTimeFor(type);
      _hour = h;
      _minute = m;
    }
  });

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: _minute),
    );
    if (t != null) {
      setState(() {
        _hour = t.hour;
        _minute = t.minute;
      });
    }
  }

  Future<void> _save() async {
    final daysOk = _days.isNotEmpty;
    setState(() => _daysError = daysOk ? null : 'Pick at least one day');
    if (!_form.currentState!.validate() || !daysOk) return;

    final input = ScheduleInput(
      type: _type,
      label: _label.text,
      time: formatTime(_hour, _minute),
      days: _days.toList(),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    final c = ref.read(scheduleControllerProvider.notifier);
    try {
      _isEdit ? await c.edit(widget.existing!.id, input) : await c.add(input);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e;
        });
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete reminder?'),
        content: Text('"${widget.existing!.label}" will stop reminding you.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('schedule-delete-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(scheduleControllerProvider.notifier)
          .remove(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final banner = formErrorMessage(_error);
    final insets = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + insets),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isEdit ? 'Edit reminder' : 'New reminder',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (banner != null) FormErrorBanner(banner),
              DropdownButtonFormField<String>(
                key: const Key('schedule-type'),
                initialValue: _type,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Type',
                  errorText: serverFieldError(_error, 'type'),
                ),
                items: [
                  for (final t in scheduleTypes)
                    DropdownMenuItem(value: t, child: Text(typeLabel(t))),
                ],
                onChanged: _saving ? null : (v) => _setType(v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('schedule-label'),
                controller: _label,
                enabled: !_saving,
                maxLength: 50,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Name',
                  hintText: 'Lunch, Leg day, Bedtime',
                  errorText: serverFieldError(_error, 'label'),
                ),
                validator: validateScheduleLabel,
                onChanged: (_) => _labelEdited = true,
              ),
              ListTile(
                key: const Key('schedule-time'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: const Text('Time'),
                subtitle: serverFieldError(_error, 'time') == null
                    ? null
                    : Text(
                        serverFieldError(_error, 'time')!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                trailing: Text(
                  formatTime(_hour, _minute),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                onTap: _saving ? null : _pickTime,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Days', style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _days = {...weekdays}),
                    child: const Text('Every day'),
                  ),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _days = {...workdays}),
                    child: const Text('Weekdays'),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final d in weekdays)
                    FilterChip(
                      key: Key('day-$d'),
                      label: Text(d[0].toUpperCase() + d.substring(1, 2)),
                      tooltip: d,
                      selected: _days.contains(d),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                      onSelected: _saving
                          ? null
                          : (on) => setState(() {
                              on ? _days.add(d) : _days.remove(d);
                              if (_days.isNotEmpty) _daysError = null;
                            }),
                    ),
                ],
              ),
              if ((_daysError ?? serverFieldError(_error, 'days')) != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    (_daysError ?? serverFieldError(_error, 'days'))!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('schedule-save'),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
              if (_isEdit) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  key: const Key('schedule-delete'),
                  onPressed: _saving ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
