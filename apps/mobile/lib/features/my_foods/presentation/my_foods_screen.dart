import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../domain/own_food.dart';
import 'add_calories_sheet.dart';
import 'own_food_controller.dart';

/// Profile → My foods: the calories the user added for foods we don't know.
class MyFoodsScreen extends ConsumerWidget {
  const MyFoodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foods = ref.watch(ownFoodsProvider);

    Future<void> edit({OwnFood? food}) async {
      final r = await showAddCaloriesSheet(
        context,
        name: food?.name ?? '',
        unit: food?.unit,
        kcal: food?.kcal,
        fixed: food != null,
      );
      if (r != null && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(ownFoodSavedMessage(r))));
      }
    }

    Future<void> delete(OwnFood food) async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Delete ${food.name}?'),
          content: const Text(
            'New logs of it will show "calories unknown" again. Meals you '
            'already saved keep their calories.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              key: const Key('own-food-delete-confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      try {
        await ref.read(ownFoodControllerProvider).delete(food.id);
      } on ApiException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My foods')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('own-food-add'),
        onPressed: edit,
        icon: const Icon(Icons.add),
        label: const Text('Add food'),
      ),
      body: switch (foods) {
        AsyncData(:final value) when value.isEmpty => const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'When a food shows "calories unknown", tap "Add calories" to '
            'enter them once. They will appear here. $ownFoodNote',
            key: Key('own-foods-empty'),
          ),
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.only(bottom: 88),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(ownFoodNote),
            ),
            for (final f in value)
              ListTile(
                key: Key('own-food-${f.id}'),
                title: Text(f.name),
                subtitle: Text(f.line),
                onTap: () => edit(food: f),
                trailing: IconButton(
                  key: Key('own-food-delete-${f.id}'),
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => delete(f),
                ),
              ),
          ],
        ),
        AsyncError() => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(ownFoodsProvider),
            child: const Text("Couldn't load your foods. Try again"),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
