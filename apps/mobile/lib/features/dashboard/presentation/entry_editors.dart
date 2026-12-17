import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/field_errors.dart';
import '../../../core/widgets/form_error_banner.dart';
import '../../voice_log/domain/draft_validators.dart';
import '../domain/dashboard.dart';
import '../domain/day_summary.dart';
import '../../my_foods/domain/own_food.dart';
import '../../my_foods/presentation/add_calories_sheet.dart';
import 'entry_edit_controller.dart';
import '../../../app/brand_icons.g.dart';

const mealSlots = ['breakfast', 'lunch', 'snack', 'dinner'];

Future<void> _sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => child,
    );

Future<void> showMealEditor(BuildContext context, LoggedMeal meal) =>
    _sheet(context, MealEditor(meal: meal));

Future<void> showExerciseEditor(BuildContext context, LoggedExercise e) =>
    _sheet(context, ExerciseEditor(exercise: e));

Future<void> showWaterList(BuildContext context, List<LoggedWater> water) =>
    _sheet(context, WaterList(water: water));

Future<void> showWaterEditor(BuildContext context, LoggedWater w) => _sheet(
  context,
  AmountEditor(
    title: 'Water at ${hhmm(w.at)}',
    kind: 'water',
    id: w.id,
    initial: '${w.ml}',
    suffix: 'ml',
    field: 'ml',
    validator: validateWaterMl,
  ),
);

Future<void> showSleepEditor(
  BuildContext context,
  int id,
  double hours, {
  String title = 'Sleep last night',
}) => _sheet(
  context,
  AmountEditor(
    title: title,
    kind: 'sleep',
    id: id,
    initial: formatNumber(hours),
    suffix: 'hours',
    field: 'hours',
    validator: validateSleepHours,
  ),
);

/// Shared save/delete plumbing: spinner, server errors, close on success.
mixin _EditorState<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final form = GlobalKey<FormState>();
  bool saving = false;
  Object? error;

  EntryEditController get edits => ref.read(entryEditControllerProvider);

  Future<void> run(Future<void> Function() call) async {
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

  Future<void> save(Future<void> Function() call) async {
    if (!form.currentState!.validate()) return;
    await run(call);
  }

  Future<void> confirmDelete(String what, Future<void> Function() call) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $what?'),
        content: const Text('It will be removed from your day.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('entry-delete-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await run(call);
  }

  /// Title, fields, banner, then Delete / Save.
  Widget frame({
    required String title,
    required List<Widget> fields,
    required VoidCallback onSave,
    required VoidCallback onDelete,
  }) {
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
              Row(
                children: [
                  TextButton.icon(
                    key: const Key('entry-delete'),
                    onPressed: saving ? null : onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(
                      iconColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('entry-save'),
                    onPressed: saving ? null : onSave,
                    child: saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoodRow {
  _FoodRow(FoodLine? f)
    : name = TextEditingController(text: f?.name ?? ''),
      qty = TextEditingController(
        text: f?.qty == null ? '' : formatNumber(f!.qty!),
      ),
      unit = TextEditingController(text: f?.unit ?? '');

  final TextEditingController name;
  final TextEditingController qty;
  final TextEditingController unit;

  void dispose() {
    name.dispose();
    qty.dispose();
    unit.dispose();
  }
}

/// Change a meal's slot and foods. Calories are recomputed by the server.
class MealEditor extends ConsumerStatefulWidget {
  const MealEditor({required this.meal, super.key});

  final LoggedMeal meal;

  @override
  ConsumerState<MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends ConsumerState<MealEditor>
    with _EditorState<MealEditor> {
  late String _slot = widget.meal.slot;
  late final List<_FoodRow> _rows = [
    for (final f in widget.meal.foods) _FoodRow(f),
    if (widget.meal.foods.isEmpty) _FoodRow(null),
  ];

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  /// Saving fills this food in every saved meal (this one too), so the sheet
  /// closes: Today and history reload with the new totals.
  Future<void> _addCalories(FoodLine f) async {
    final r = await showAddCaloriesSheet(context, name: f.name, unit: f.unit);
    if (r == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(ownFoodSavedMessage(r))));
  }

  @override
  Widget build(BuildContext context) {
    return frame(
      title: 'Edit meal',
      fields: [
        DropdownButtonFormField<String>(
          key: const Key('meal-slot'),
          initialValue: _slot,
          decoration: InputDecoration(
            labelText: 'Meal',
            errorText: serverFieldError(error, 'meal_slot'),
          ),
          items: [
            for (final s in mealSlots)
              DropdownMenuItem(
                value: s,
                child: Text(s[0].toUpperCase() + s.substring(1)),
              ),
          ],
          onChanged: (v) => setState(() => _slot = v ?? _slot),
        ),
        const SizedBox(height: 8),
        for (final (i, r) in _rows.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: TextFormField(
                    key: Key('food-name-$i'),
                    controller: r.name,
                    decoration: InputDecoration(
                      labelText: 'Food',
                      errorText: serverFieldError(error, 'items.$i.name'),
                    ),
                    validator: validateFoodName,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    key: Key('food-qty-$i'),
                    controller: r.qty,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Qty',
                      errorText: serverFieldError(error, 'items.$i.qty'),
                    ),
                    validator: validateQty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    key: Key('food-unit-$i'),
                    controller: r.unit,
                    decoration: const InputDecoration(labelText: 'Unit'),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove food',
                  onPressed: _rows.length == 1
                      ? null
                      : () => setState(() => _rows.removeAt(i).dispose()),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('food-add'),
            onPressed: _rows.length >= 30
                ? null
                : () => setState(() => _rows.add(_FoodRow(null))),
            icon: const Icon(Icons.add),
            label: const Text('Add food'),
          ),
        ),
        for (final f in widget.meal.foods.where((f) => f.kcal == null))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: ActionChip(
              key: Key('meal-add-kcal-${f.name}'),
              avatar: const Icon(Icons.add, size: 18),
              label: Text('Add calories for ${f.name}'),
              onPressed: () => _addCalories(f),
            ),
          ),
        Text(
          'Calories are recalculated from our food list when you save.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
      onSave: () => save(
        () => edits.saveMeal(widget.meal.id, _slot, [
          for (final r in _rows)
            FoodInput(name: r.name.text, qty: r.qty.text, unit: r.unit.text),
        ]),
      ),
      onDelete: () => confirmDelete(
        'this meal',
        () => edits.delete('meals', widget.meal.id),
      ),
    );
  }
}

/// Change an exercise logged in the app. Sets/reps/weight are kept as is.
class ExerciseEditor extends ConsumerStatefulWidget {
  const ExerciseEditor({required this.exercise, super.key});

  final LoggedExercise exercise;

  @override
  ConsumerState<ExerciseEditor> createState() => _ExerciseEditorState();
}

class _ExerciseEditorState extends ConsumerState<ExerciseEditor>
    with _EditorState<ExerciseEditor> {
  late final _name = TextEditingController(text: widget.exercise.name);
  late final _minutes = TextEditingController(
    text: _fmt(widget.exercise.durationMin),
  );
  late final _km = TextEditingController(
    text: _fmt(widget.exercise.distanceKm),
  );

  static String _fmt(double? v) => v == null ? '' : formatNumber(v);

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    _km.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return frame(
      title: 'Edit exercise',
      fields: [
        TextFormField(
          key: const Key('exercise-name'),
          controller: _name,
          decoration: InputDecoration(
            labelText: 'Exercise',
            errorText: serverFieldError(error, 'name'),
          ),
          validator: validateExerciseName,
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: const Key('exercise-minutes'),
          controller: _minutes,
          keyboardType: decimal,
          decoration: InputDecoration(
            labelText: 'Minutes',
            errorText: serverFieldError(error, 'duration_min'),
          ),
          validator: validateDurationMin,
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: const Key('exercise-km'),
          controller: _km,
          keyboardType: decimal,
          decoration: InputDecoration(
            labelText: 'Distance (km)',
            errorText: serverFieldError(error, 'distance_km'),
          ),
          validator: validateDistanceKm,
        ),
      ],
      onSave: () => save(
        () => edits.saveExercise(
          widget.exercise.id,
          name: _name.text,
          durationMin: _minutes.text,
          distanceKm: _km.text,
        ),
      ),
      onDelete: () => confirmDelete(
        'this exercise',
        () => edits.delete('exercises', widget.exercise.id),
      ),
    );
  }
}

/// One number (water ml, sleep hours) plus delete.
class AmountEditor extends ConsumerStatefulWidget {
  const AmountEditor({
    required this.title,
    required this.kind,
    required this.id,
    required this.initial,
    required this.suffix,
    required this.field,
    required this.validator,
    super.key,
  });

  final String title;

  /// water | sleep
  final String kind;
  final int id;
  final String initial;
  final String suffix;
  final String field;
  final String? Function(String?) validator;

  @override
  ConsumerState<AmountEditor> createState() => _AmountEditorState();
}

class _AmountEditorState extends ConsumerState<AmountEditor>
    with _EditorState<AmountEditor> {
  late final _value = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return frame(
      title: w.title,
      fields: [
        TextFormField(
          key: const Key('amount'),
          controller: _value,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            suffixText: w.suffix,
            errorText: serverFieldError(error, w.field),
          ),
          validator: w.validator,
        ),
      ],
      onSave: () => save(
        () => w.kind == 'water'
            ? edits.saveWater(w.id, _value.text)
            : edits.saveSleep(w.id, _value.text),
      ),
      onDelete: () => confirmDelete(
        w.kind == 'water' ? 'this water' : 'this sleep',
        () => edits.delete(w.kind, w.id),
      ),
    );
  }
}

/// Today's water entries; tap one to change or delete it.
class WaterList extends StatelessWidget {
  const WaterList({required this.water, super.key});

  final List<LoggedWater> water;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Water today',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          for (final w in water)
            ListTile(
              key: Key('water-${w.id}'),
              leading: const Icon(BrandIcons.water),
              title: Text('${w.ml} ml'),
              subtitle: Text(hhmm(w.at)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () {
                // This sheet's context goes away on pop; open the editor
                // from the navigator's.
                final nav = Navigator.of(context)..pop();
                showWaterEditor(nav.context, w);
              },
            ),
        ],
      ),
    );
  }
}
