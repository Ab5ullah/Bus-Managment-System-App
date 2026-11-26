import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/router/app_router.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/offline_banner.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';

class SafarLineApp extends ConsumerStatefulWidget {
  const SafarLineApp({super.key});

  @override
  ConsumerState<SafarLineApp> createState() => _SafarLineAppState();
}

class _SafarLineAppState extends ConsumerState<SafarLineApp> {
  StreamSubscription<void>? _sessionExpiredSub;
  bool _showingSessionDialog = false;

  @override
  void initState() {
    super.initState();
    _sessionExpiredSub =
        ref.read(sessionExpiredControllerProvider).stream.listen((_) {
      _handleSessionExpired();
    });
  }

  Future<void> _handleSessionExpired() async {
    if (_showingSessionDialog) return;
    final ctx = rootNavigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    _showingSessionDialog = true;
    try {
      await ref.read(authSessionProvider.notifier).forceClearLocalSession();
      if (!ctx.mounted) return;
      final l10n = AppLocalizations.of(ctx);
      final router = ref.read(appRouterProvider);
      final currentPath = router.routeInformationProvider.value.uri.toString();

      await AppDialogs.showBlockingNotice(
        ctx,
        title: l10n.dialogSessionExpiredTitle,
        body: l10n.dialogSessionExpiredBody,
        buttonLabel: l10n.logIn,
      );
      if (ctx.mounted) {
        router.go(
          AppRoutes.login,
          extra: LoginRouteArgs(
            returnTo: currentPath == AppRoutes.login ? null : currentPath,
          ),
        );
      }
    } finally {
      _showingSessionDialog = false;
    }
  }

  @override
  void dispose() {
    _sessionExpiredSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        return Column(
          children: [
            const OfflineBanner(),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        );
      },
    );
  }
}
