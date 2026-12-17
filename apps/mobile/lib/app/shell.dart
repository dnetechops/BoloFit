import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/health_profile/data/incoming_files.dart';
import '../features/health_profile/presentation/scan_report.dart';
import '../features/health_sync/presentation/health_sync_controller.dart';
import '../features/schedule/presentation/schedule_controller.dart';
import '../features/voice_log/presentation/offline_queue.dart';
import 'router.dart';

/// Bottom navigation for the signed-in app.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<void>? _arrivals;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    // Health sync on every return to the app (throttled in the controller),
    // which also covers coming back from the Health Connect install/permission screens.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(healthSyncControllerProvider.notifier).onResume();
        // Logs kept offline go out as soon as the app is back.
        ref.read(offlineQueueProvider.notifier).flush();
      },
    );
    // A lab PDF opened with the app (also one that arrived before sign-in).
    final incoming = ref.read(incomingFilesProvider);
    _arrivals = incoming.arrivals.listen((_) => _importReport());
    WidgetsBinding.instance.addPostFrameCallback((_) => _importReport());
  }

  /// Health profile -> consent if needed -> read the PDF -> check screen.
  Future<void> _importReport() async {
    if (_importing) return;
    _importing = true;
    try {
      final path = await ref.read(incomingFilesProvider).take();
      if (path == null || !mounted) return;
      context.go(Routes.health);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await importReceivedReport(context, ref, path);
    } finally {
      _importing = false;
    }
  }

  @override
  void dispose() {
    _arrivals?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  @override
  Widget build(BuildContext context) {
    // Loads schedules and re-plans local reminders on sign-in / app start.
    ref.watch(scheduleControllerProvider);
    // Checks Health access and syncs on app open.
    ref.watch(healthSyncControllerProvider);
    // Loads logs kept offline and sends them (M29).
    ref.watch(offlineQueueProvider);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Week',
          ),
          NavigationDestination(
            icon: Icon(Icons.mic_none),
            selectedIcon: Icon(Icons.mic),
            label: 'Log',
          ),
          NavigationDestination(
            icon: Icon(Icons.alarm_outlined),
            selectedIcon: Icon(Icons.alarm),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
