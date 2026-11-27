import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/cnic_masker.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/error_view.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/core/widgets/skeleton_loader.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/presentation/providers/profile_provider.dart';

/// SCR-050: Passenger Profile — displays avatar initials, phone/email (`O-16`),
/// gender, date of birth, masked CNIC, emergency contact, quick links to Saved
/// Passengers & Settings, and D-08 Log out confirmation.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  UserProfile? _profile;
  bool _isLoading = true;
  bool _isShowingCached = false;
  bool _isLoggingOut = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(authSessionProvider).isAuthenticated) {
        _loadProfile();
      }
    });
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = _profile == null;
      _errorMessage = null;
      _isShowingCached = false;
    });

    final res = await ref.read(getProfileUseCaseProvider).call();
    if (!mounted) return;
    final sessionUser = ref.read(authSessionProvider).user;

    await res.when(
      success: (loaded) async {
        setState(() {
          _profile = loaded.mergeSessionUser(sessionUser);
          _isLoading = false;
          _isShowingCached = false;
          _errorMessage = null;
        });
      },
      failure: (failure) async {
        if (failure is NetworkFailure || failure is TimeoutFailure) {
          final cached =
              await ref.read(profileLocalDataSourceProvider).getCachedProfile();
          if (!mounted) return;
          if (cached != null) {
            setState(() {
              _profile = cached.mergeSessionUser(sessionUser);
              _isLoading = false;
              _isShowingCached = true;
              _errorMessage = null;
            });
            return;
          }
        }
        setState(() {
          _isLoading = false;
          _errorMessage = ErrorMessageMapper.resolve(failure, context.l10n);
        });
      },
    );
  }

  Future<void> _openEdit(UserProfile profile) async {
    final updated = await context.push<bool>(
      AppRoutes.editProfile,
      extra: profile,
    );
    if (updated == true && mounted) {
      await _loadProfile();
    }
  }

  Future<void> _confirmLogout() async {
    if (_isLoggingOut) return;
    final l10n = context.l10n;
    final confirmed = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogLogoutTitle,
      body: l10n.dialogLogoutBody,
      confirmLabel: l10n.logOut,
      cancelLabel: l10n.cancel,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isLoggingOut = true);
    await ref.read(authSessionProvider.notifier).logout();
    if (!mounted) return;
    AppSnackbar.showSuccess(context, l10n.logoutSuccess);
    context.go(AppRoutes.home);
  }

  String _genderDisplay(String gender, AppLocalizations l10n) {
    return switch (gender.trim().toUpperCase()) {
      'FEMALE' => l10n.genderFemale,
      'OTHER' => l10n.genderOther,
      _ => l10n.genderMale,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = ref.watch(authSessionProvider);

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: SafarAppBar(title: l10n.profileTitle),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.guestProfileTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: l10n.logIn,
                        onPressed: () => context.push(
                          AppRoutes.login,
                          extra: const LoginRouteArgs(
                            returnTo: AppRoutes.profile,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final displayProfile = _profile?.mergeSessionUser(auth.user);

    return Scaffold(
      appBar: SafarAppBar(
        title: l10n.profileTitle,
        actions: [
          if (displayProfile != null)
            IconButton(
              onPressed: () => _openEdit(displayProfile),
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.editTooltip,
            ),
        ],
      ),
      body: _buildBody(context, l10n, displayProfile),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    UserProfile? profile,
  ) {
    final theme = Theme.of(context);
    final safar = context.safarColors;

    if (_isLoading && profile == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            SkeletonLoader(height: 120),
            SizedBox(height: 12),
            SkeletonLoader(height: 180),
            SizedBox(height: 12),
            SkeletonLoader(height: 112),
          ],
        ),
      );
    }

    if (profile == null) {
      return ErrorView(
        message: _errorMessage ?? l10n.errorServer,
        onRetry: _loadProfile,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (_isShowingCached) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: safar.secondarySurface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                l10n.showingOfflineCached,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: safar.mutedForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.14),
                    child: Text(
                      profile.initials,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.fullName,
                          style: theme.textTheme.titleLarge,
                        ),
                        if (profile.phone.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            profile.phone,
                            style: AppTypography.mono(
                              fontSize: 13,
                              color: safar.mutedForeground,
                            ),
                          ),
                        ],
                        if (profile.email != null &&
                            profile.email!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            profile.email!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: safar.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _ProfileInfoRow(
                    label: l10n.genderLabel,
                    value: _genderDisplay(profile.gender, l10n),
                  ),
                  _ProfileInfoRow(
                    label: l10n.dateOfBirthLabel,
                    value: profile.dateOfBirth != null
                        ? DateTimeUtils.formatApiDate(profile.dateOfBirth!)
                        : l10n.notProvidedLabel,
                    isMono: profile.dateOfBirth != null,
                  ),
                  _ProfileInfoRow(
                    label: l10n.cnicIdLabel,
                    value: profile.cnicOrId.isNotEmpty
                        ? CnicMasker.mask(profile.cnicOrId)
                        : l10n.notProvidedLabel,
                    isMono: profile.cnicOrId.isNotEmpty,
                  ),
                  _ProfileInfoRow(
                    label: l10n.emergencyContactLabel,
                    value: profile.emergencyContact.isNotEmpty
                        ? profile.emergencyContact
                        : l10n.notProvidedLabel,
                    isMono: profile.emergencyContact.isNotEmpty,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.group_outlined),
                  title: Text(l10n.savedPassengersTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.savedPassengers),
                ),
                Divider(height: 1, color: safar.border),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(l10n.settingsTitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.settings),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _isLoggingOut ? null : _confirmLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: safar.danger,
                side: BorderSide(color: safar.danger),
              ),
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded, size: 18),
              label: Text(l10n.logOut),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.label,
    required this.value,
    this.isMono = false,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isMono;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safar = context.safarColors;
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: safar.mutedForeground,
              ),
            ),
          ),
          Text(
            value,
            style: isMono
                ? AppTypography.mono(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  )
                : theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ],
      ),
    );
  }
}
