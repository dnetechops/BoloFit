import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/field_errors.dart';
import '../../../core/auth/auth_user.dart';
import '../../../core/config/timezones.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../domain/profile_update.dart';
import '../domain/profile_validators.dart';

/// Profile fields form used by onboarding and "Edit profile".
/// Holds only UI state (text controllers); validation lives in the domain layer.
class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({
    required this.initial,
    required this.submitLabel,
    required this.onSubmit,
    this.busy = false,
    this.error,
    this.showName = true,
    this.secondaryAction,
    super.key,
  });

  final AuthUser initial;
  final String submitLabel;
  final ValueChanged<ProfileUpdate> onSubmit;
  final bool busy;
  final Object? error;
  final bool showName;
  final Widget? secondaryAction;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.name);
  late final _height = TextEditingController(
    text: _num(widget.initial.heightCm),
  );
  late final _weight = TextEditingController(
    text: _num(widget.initial.weightKg),
  );
  late final _water = TextEditingController(
    text: '${widget.initial.dailyWaterGoalMl}',
  );
  late final _steps = TextEditingController(
    text: '${widget.initial.dailyStepGoal}',
  );
  late TextEditingController _timezone;
  late final _kcal = TextEditingController(
    text: widget.initial.dailyKcalGoal?.toString() ?? '',
  );
  late String? _activity = widget.initial.activityLevel;
  late DateTime? _dob = widget.initial.dateOfBirth;
  late String? _sex = widget.initial.sex;

  static String _num(double? v) => v == null
      ? ''
      : (v == v.roundToDouble() ? v.toInt().toString() : v.toString());

  @override
  void dispose() {
    for (final c in [_name, _height, _weight, _water, _steps, _kcal]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 30),
      firstDate: DateTime(1900, 1, 2),
      lastDate: now.subtract(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    widget.onSubmit(
      ProfileUpdate(
        name: _name.text,
        timezone: _timezone.text.trim(),
        heightCm: ProfileValidators.parseOptionalDouble(_height.text),
        weightKg: ProfileValidators.parseOptionalDouble(_weight.text),
        dateOfBirth: _dob,
        sex: _sex,
        dailyWaterGoalMl: int.parse(_water.text.trim()),
        dailyStepGoal: int.parse(_steps.text.trim()),
        dailyKcalGoal: int.tryParse(_kcal.text.trim()),
        activityLevel: _activity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zones = ref.watch(timezoneNamesProvider);
    final banner = formErrorMessage(widget.error);
    String? server(String f) => serverFieldError(widget.error, f);
    const gap = SizedBox(height: 16);

    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (banner != null) FormErrorBanner(banner),
          if (widget.showName) ...[
            TextFormField(
              key: const Key('profile-name'),
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Name',
                errorText: server('name'),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) ? 'Enter your name' : null,
            ),
            gap,
          ],
          Autocomplete<String>(
            initialValue: TextEditingValue(text: widget.initial.timezone),
            optionsBuilder: (value) {
              final q = value.text.toLowerCase();
              if (q.isEmpty) return const Iterable<String>.empty();
              return zones.where((z) => z.toLowerCase().contains(q)).take(20);
            },
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
              _timezone = controller;
              return TextFormField(
                key: const Key('profile-timezone'),
                controller: controller,
                focusNode: focusNode,
                decoration: InputDecoration(
                  labelText: 'Timezone',
                  helperText: 'Detected from your phone. Reminders use this.',
                  errorText: server('timezone'),
                ),
                validator: ProfileValidators.timezone(zones.toSet()),
              );
            },
          ),
          gap,
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('profile-height'),
                  controller: _height,
                  decoration: InputDecoration(
                    labelText: 'Height',
                    suffixText: 'cm',
                    errorText: server('height_cm'),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: ProfileValidators.height,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  key: const Key('profile-weight'),
                  controller: _weight,
                  decoration: InputDecoration(
                    labelText: 'Weight',
                    suffixText: 'kg',
                    errorText: server('weight_kg'),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: ProfileValidators.weight,
                ),
              ),
            ],
          ),
          gap,
          InkWell(
            key: const Key('profile-dob'),
            onTap: _pickDob,
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Date of birth',
                errorText: server('date_of_birth'),
                suffixIcon: _dob == null
                    ? const Icon(Icons.calendar_today_outlined)
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _dob = null),
                      ),
              ),
              child: Text(
                _dob == null ? 'Not set' : AuthUser.formatDate(_dob!),
              ),
            ),
          ),
          gap,
          DropdownButtonFormField<String?>(
            key: const Key('profile-sex'),
            initialValue: _sex,
            decoration: InputDecoration(
              labelText: 'Sex',
              errorText: server('sex'),
            ),
            items: [
              for (final e in sexOptions.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _sex = v),
          ),
          gap,
          DropdownButtonFormField<String?>(
            key: const Key('profile-activity'),
            initialValue: _activity,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'How active is a typical day?',
              errorText: server('activity_level'),
            ),
            items: [
              for (final e in activityOptions.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => setState(() => _activity = v),
          ),
          gap,
          TextFormField(
            key: const Key('profile-kcal'),
            controller: _kcal,
            decoration: InputDecoration(
              labelText: 'Daily calorie goal',
              suffixText: 'kcal',
              helperText: kcalFieldHelper(widget.initial.kcalTarget),
              helperMaxLines: 4,
              errorText: server('daily_kcal_goal'),
            ),
            keyboardType: TextInputType.number,
            validator: ProfileValidators.kcalGoal,
          ),
          gap,
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('profile-water'),
                  controller: _water,
                  decoration: InputDecoration(
                    labelText: 'Water goal',
                    suffixText: 'ml',
                    errorText: server('daily_water_goal_ml'),
                  ),
                  keyboardType: TextInputType.number,
                  validator: ProfileValidators.waterGoal,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  key: const Key('profile-steps'),
                  controller: _steps,
                  decoration: InputDecoration(
                    labelText: 'Step goal',
                    errorText: server('daily_step_goal'),
                  ),
                  keyboardType: TextInputType.number,
                  validator: ProfileValidators.stepGoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('profile-submit'),
            onPressed: widget.busy ? null : _submit,
            child: widget.busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.submitLabel),
          ),
          if (widget.secondaryAction != null) ...[
            const SizedBox(height: 8),
            widget.secondaryAction!,
          ],
        ],
      ),
    );
  }
}
