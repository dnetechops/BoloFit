import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../dashboard/domain/day_summary.dart' show formatNumber;
import '../domain/draft_validators.dart';
import '../domain/voice_log_draft.dart';
import '../../my_foods/presentation/add_calories_sheet.dart';
import 'log_controller.dart';
import '../../../app/brand_icons.g.dart';

/// Card shell shared by every entry type: icon, title, delete.
class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entryId,
    required this.icon,
    required this.title,
    required this.children,
    this.trailing,
  });

  final int entryId;
  final IconData icon;
  final Widget title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    key: Key('entry-$entryId'),
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(child: title),
              ?trailing,
              Consumer(
                builder: (context, ref, _) => IconButton(
                  key: Key('entry-delete-$entryId'),
                  tooltip: 'Remove entry',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => ref
                      .read(logControllerProvider.notifier)
                      .removeEntry(entryId),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Small text field bound to a number. Invalid text is caught by the Form.
class NumberField extends StatelessWidget {
  const NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.validator,
    this.integer = false,
    this.width = 96,
    super.key,
  });

  final String label;
  final num? value;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String> validator;
  final bool integer;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: TextFormField(
      initialValue: value == null ? '' : formatNumber(value!.toDouble()),
      decoration: InputDecoration(labelText: label, isDense: true),
      keyboardType: TextInputType.numberWithOptions(decimal: !integer),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator,
      onChanged: onChanged,
    ),
  );
}

String _title(String s) => s[0].toUpperCase() + s.substring(1);

class MealTile extends ConsumerWidget {
  const MealTile(this.meal, {super.key});

  final MealDraft meal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(logControllerProvider.notifier);
    final theme = Theme.of(context);
    final id = meal.id;
    final kcal = formatNumber(meal.kcalKnown.roundToDouble());

    return _EntryCard(
      entryId: id,
      icon: BrandIcons.nutrition,
      title: DropdownButton<String>(
        key: Key('meal-slot-$id'),
        value: meal.slot,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        style: theme.textTheme.titleMedium,
        items: [
          for (final s in mealSlots)
            DropdownMenuItem(value: s, child: Text(_title(s))),
        ],
        onChanged: (s) => c.updateEntry(meal.copyWith(slot: s)),
      ),
      trailing: Text(
        meal.kcalIncomplete ? '≈ $kcal kcal +' : '≈ $kcal kcal',
        key: Key('meal-kcal-$id'),
        style: theme.textTheme.titleSmall,
      ),
      children: [
        for (var i = 0; i < meal.items.length; i++)
          _FoodItemRow(
            // Includes the count: rows re-key (and re-read the model) when one is added/removed.
            key: Key('item-$id-$i-${meal.items.length}'),
            entryId: id,
            index: i,
            item: meal.items[i],
            canRemove: meal.items.length > 1,
          ),
        TextButton.icon(
          key: Key('meal-add-item-$id'),
          onPressed: () => c.addFoodItem(id),
          icon: const Icon(Icons.add),
          label: const Text('Add item'),
        ),
      ],
    );
  }
}

class _FoodItemRow extends ConsumerWidget {
  const _FoodItemRow({
    required this.entryId,
    required this.index,
    required this.item,
    required this.canRemove,
    super.key,
  });

  final int entryId;
  final int index;
  final FoodItemDraft item;
  final bool canRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(logControllerProvider.notifier);
    void update(FoodItemDraft next) => c.updateFoodItem(entryId, index, next);
    final k = '$entryId-$index';

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                // A new revision (tapped suggestion) rebuilds the field with
                // the new name; typing keeps the same field.
                child: KeyedSubtree(
                  key: ValueKey(item.revision),
                  child: TextFormField(
                    key: Key('item-name-$k'),
                    initialValue: item.name,
                    decoration: const InputDecoration(
                      labelText: 'Food',
                      isDense: true,
                    ),
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: validateFoodName,
                    onChanged: (v) => update(item.withName(v)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              NumberField(
                key: Key('item-qty-$k'),
                label: 'Qty',
                width: 64,
                value: item.qty,
                validator: validateQty,
                onChanged: (v) {
                  if (validateQty(v) == null) {
                    update(item.withQty(parseNumber(v)));
                  }
                },
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 80,
                child: TextFormField(
                  key: Key('item-unit-$k'),
                  initialValue: item.unit ?? '',
                  decoration: const InputDecoration(
                    labelText: 'Unit',
                    isDense: true,
                  ),
                  onChanged: (v) => update(item.withUnit(v)),
                ),
              ),
              IconButton(
                key: Key('item-remove-$k'),
                tooltip: 'Remove item',
                icon: const Icon(Icons.close),
                onPressed: canRemove
                    ? () => c.removeFoodItem(entryId, index)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          KcalBadge(item, key: Key('item-kcal-$k')),
          if (item.status == KcalStatus.notFound || item.suggestion != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (item.suggestion case final s?)
                    ActionChip(
                      key: Key('item-suggest-$k'),
                      avatar: const Icon(Icons.auto_fix_high, size: 18),
                      label: Text('Did you mean ${s.name}?'),
                      onPressed: () => update(item.acceptSuggestion()),
                    ),
                  if (item.status == KcalStatus.notFound &&
                      item.name.trim().isNotEmpty)
                    ActionChip(
                      key: Key('item-add-kcal-$k'),
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Add calories'),
                      onPressed: () async {
                        final r = await showAddCaloriesSheet(
                          context,
                          name: item.name,
                          unit: item.unit,
                        );
                        final perQty = r?.kcalPerQty(item.unit);
                        if (perQty != null) {
                          c.applyOwnFood(item.name, item.unit, perQty);
                        }
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "240 kcal · estimated" / "Not in food list" / "kcal on save".
class KcalBadge extends StatelessWidget {
  const KcalBadge(this.item, {super.key});

  final FoodItemDraft item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, bg, fg) = switch (item.status) {
      KcalStatus.estimated => (
        '${formatNumber(item.kcal!.roundToDouble())} kcal · estimated',
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      KcalStatus.own => (
        '${formatNumber(item.kcal!.roundToDouble())} kcal · your number',
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      KcalStatus.notFound => (
        'Not in food list · calories unknown',
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      KcalStatus.onSave => (
        'Calories checked on save',
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}

class ExerciseTile extends ConsumerWidget {
  const ExerciseTile(this.exercise, {super.key});

  final ExerciseDraft exercise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(logControllerProvider.notifier);
    final e = exercise;
    final id = e.id;

    void num(
      String v,
      FormFieldValidator<String> check,
      ExerciseDraft Function(double?) apply,
    ) {
      if (check(v) == null) c.updateEntry(apply(parseNumber(v)));
    }

    return _EntryCard(
      entryId: id,
      icon: BrandIcons.activity,
      title: Text('Exercise', style: Theme.of(context).textTheme.titleMedium),
      children: [
        TextFormField(
          key: Key('exercise-name-$id'),
          initialValue: e.name,
          decoration: const InputDecoration(
            labelText: 'Exercise',
            isDense: true,
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: validateExerciseName,
          onChanged: (v) => c.updateEntry(e.copyWith(name: v)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            NumberField(
              key: Key('exercise-sets-$id'),
              label: 'Sets',
              width: 72,
              integer: true,
              value: e.sets,
              validator: validateSets,
              onChanged: (v) => num(
                v,
                validateSets,
                (n) => e.copyWith(sets: () => n?.toInt()),
              ),
            ),
            NumberField(
              key: Key('exercise-reps-$id'),
              label: 'Reps',
              width: 72,
              integer: true,
              value: e.reps,
              validator: validateReps,
              onChanged: (v) => num(
                v,
                validateReps,
                (n) => e.copyWith(reps: () => n?.toInt()),
              ),
            ),
            NumberField(
              key: Key('exercise-weight-$id'),
              label: 'kg',
              width: 72,
              value: e.weightKg,
              validator: validateWeightKg,
              onChanged: (v) => num(
                v,
                validateWeightKg,
                (n) => e.copyWith(weightKg: () => n),
              ),
            ),
            NumberField(
              key: Key('exercise-duration-$id'),
              label: 'Minutes',
              value: e.durationMin,
              validator: validateDurationMin,
              onChanged: (v) => num(
                v,
                validateDurationMin,
                (n) => e.copyWith(durationMin: () => n),
              ),
            ),
            NumberField(
              key: Key('exercise-distance-$id'),
              label: 'km',
              width: 72,
              value: e.distanceKm,
              validator: validateDistanceKm,
              onChanged: (v) => num(
                v,
                validateDistanceKm,
                (n) => e.copyWith(distanceKm: () => n),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class WaterTile extends ConsumerWidget {
  const WaterTile(this.water, {super.key});

  final WaterDraft water;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(logControllerProvider.notifier);
    return _EntryCard(
      entryId: water.id,
      icon: BrandIcons.water,
      title: Text('Water', style: Theme.of(context).textTheme.titleMedium),
      children: [
        NumberField(
          key: Key('water-ml-${water.id}'),
          label: 'ml',
          width: 120,
          integer: true,
          value: water.ml,
          validator: validateWaterMl,
          onChanged: (v) {
            if (validateWaterMl(v) == null) {
              c.updateEntry(water.withMl(parseNumber(v)));
            }
          },
        ),
      ],
    );
  }
}

class SleepTile extends ConsumerWidget {
  const SleepTile(this.sleep, {super.key});

  final SleepDraft sleep;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(logControllerProvider.notifier);
    return _EntryCard(
      entryId: sleep.id,
      icon: BrandIcons.sleep,
      title: Text('Sleep', style: Theme.of(context).textTheme.titleMedium),
      children: [
        NumberField(
          key: Key('sleep-hours-${sleep.id}'),
          label: 'Hours',
          width: 120,
          value: sleep.hours,
          validator: validateSleepHours,
          onChanged: (v) {
            if (validateSleepHours(v) == null) {
              c.updateEntry(sleep.withHours(parseNumber(v)));
            }
          },
        ),
      ],
    );
  }
}
