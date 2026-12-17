import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/field_errors.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../../dashboard/domain/day_summary.dart' show formatNumber;
import '../../voice_log/domain/draft_validators.dart';
import '../domain/own_food.dart';
import 'own_food_controller.dart';

/// "Add calories for this food". From a card or a meal, [name] and [unit] are
/// fixed (the food as logged); from My foods they can be typed. Returns the
/// saved food, or null when dismissed.
Future<OwnFoodSaved?> showAddCaloriesSheet(
  BuildContext context, {
  String name = '',
  String? unit,
  double? kcal,
  bool fixed = true,
}) => showModalBottomSheet<OwnFoodSaved>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) =>
      AddCaloriesSheet(name: name, unit: unit, kcal: kcal, fixed: fixed),
);

class AddCaloriesSheet extends ConsumerStatefulWidget {
  const AddCaloriesSheet({
    required this.name,
    this.unit,
    this.kcal,
    this.fixed = true,
    super.key,
  });

  final String name;
  final String? unit;
  final double? kcal;
  final bool fixed;

  @override
  ConsumerState<AddCaloriesSheet> createState() => _AddCaloriesSheetState();
}

class _AddCaloriesSheetState extends ConsumerState<AddCaloriesSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.name);
  late final _unit = TextEditingController(text: widget.unit ?? '');
  late final _kcal = TextEditingController(
    text: widget.kcal == null ? '' : formatNumber(widget.kcal!),
  );
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _unit.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _kcal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(ownFoodControllerProvider)
          .save(name: _name.text, unit: _unit.text, kcal: _kcal.text);
      if (mounted) Navigator.of(context).pop(r);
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
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.fixed ? 'Add calories for ${widget.name}' : 'Add a food',
                style: text.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Check the pack label, the recipe or the restaurant menu.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 16),
              if (banner != null) FormErrorBanner(banner),
              if (!widget.fixed) ...[
                TextFormField(
                  key: const Key('own-food-name'),
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: 'Food',
                    errorText: serverFieldError(_error, 'name'),
                  ),
                  validator: validateFoodName,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('own-food-unit'),
                  controller: _unit,
                  decoration: InputDecoration(
                    labelText: 'Unit (optional)',
                    helperText: 'e.g. piece, bowl, g. Empty = one serving',
                    errorText: serverFieldError(_error, 'unit'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                key: const Key('own-food-kcal'),
                controller: _kcal,
                autofocus: widget.fixed,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: kcalFieldLabel(_unit.text),
                  suffixText: 'kcal',
                  helperText: ownFoodNote,
                  helperMaxLines: 3,
                  errorText: serverFieldError(_error, 'kcal'),
                ),
                validator: validateOwnKcal,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('own-food-save'),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
