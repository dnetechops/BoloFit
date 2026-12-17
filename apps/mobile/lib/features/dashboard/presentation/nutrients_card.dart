import 'package:material_ui/material_ui.dart';

/// Vitamins and minerals, or protein/carbs/fat, as plain amounts (Today, a day, a week's average).
/// No targets, colours or verdicts: the app is not a medical device.
class NutrientsCard extends StatelessWidget {
  const NutrientsCard({
    required this.title,
    required this.rows,
    required this.partial,
    this.note =
        'From USDA FoodData Central; dishes use a typical home '
        'recipe. Amounts only, not a target or advice.',
    super.key,
  });

  /// Source line under the rows.
  final String note;

  final String title;

  /// (name, label) pairs, e.g. ("Iron", "6.2+ mg").
  final List<(String, String)> rows;

  /// Some foods had no data: explains the "+".
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final (name, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(child: Text(name)),
                    Text(value, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Text(
              [
                if (partial) '+ some foods have no data for this yet.',
                note,
              ].join(' '),
              key: const Key('nutrients-note'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
