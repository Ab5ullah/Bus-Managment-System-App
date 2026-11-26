import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';

/// GC-02: 4-tab Bottom Navigation shell (`Home`, `Routes`, `My Bookings`, `More`).
///
/// Re-tapping the currently active tab pops back to that tab's root route.
class SafarBottomNavShell extends StatelessWidget {
  const SafarBottomNavShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safar = context.safarColors;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: safar.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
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
    );
  }
}
