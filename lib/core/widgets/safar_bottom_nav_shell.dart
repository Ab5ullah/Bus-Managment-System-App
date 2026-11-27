import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';

/// GC-02: 4-tab Bottom Navigation shell (`Home`, `Routes`, `My Bookings`, `More`).
///
/// Re-tapping the currently active tab pops back to that tab's root route,
/// and pressing system back twice within 2 seconds exits the app cleanly
/// (Functional Spec Section 4).
class SafarBottomNavShell extends StatefulWidget {
  const SafarBottomNavShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  State<SafarBottomNavShell> createState() => _SafarBottomNavShellState();
}

class _SafarBottomNavShellState extends State<SafarBottomNavShell> {
  DateTime? _lastBackPressedAt;

  void _handleRootBack() {
    final now = DateTime.now();
    if (_lastBackPressedAt != null &&
        now.difference(_lastBackPressedAt!) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackPressedAt = now;
    AppSnackbar.showInfo(context, context.l10n.pressBackAgainToExit);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safar = context.safarColors;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleRootBack();
        }
      },
      child: Scaffold(
        body: widget.navigationShell,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: safar.border, width: 1)),
          ),
          child: BottomNavigationBar(
            currentIndex: widget.navigationShell.currentIndex,
            onTap: (index) => widget.navigationShell.goBranch(
              index,
              initialLocation: index == widget.navigationShell.currentIndex,
            ),
            items: [
              BottomNavigationBarItem(
                icon: const Icon(Icons.search_rounded),
                activeIcon: const Icon(Icons.search_rounded),
                label: l10n.navHome,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.alt_route_rounded),
                activeIcon: const Icon(Icons.alt_route_rounded),
                label: l10n.navRoutes,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.confirmation_number_outlined),
                activeIcon: const Icon(Icons.confirmation_number_rounded),
                label: l10n.navMyBookings,
              ),
              BottomNavigationBarItem(
                icon: const Icon(Icons.menu_rounded),
                activeIcon: const Icon(Icons.menu_rounded),
                label: l10n.navMore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
