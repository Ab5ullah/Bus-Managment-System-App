import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/date_time_utils.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/presentation/providers/profile_provider.dart';
import 'package:bus_app/features/profile/presentation/widgets/gender_selector_chips.dart';

/// SCR-051: Edit Profile (`PATCH /api/accounts/profile/` per O-15, `D-09`
/// discard prompt on unsaved edits, Section 5.4 validations).
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({
    super.key,
    this.initialProfile,
  });

  final UserProfile? initialProfile;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _cnicCtrl = TextEditingController();
  final TextEditingController _emergencyCtrl = TextEditingController();

  late String _initialName;
  late String _initialGender;
  DateTime? _initialDob;
  late String _initialCnic;
  late String _initialEmergency;

  late String _gender;
  DateTime? _dob;
  bool _isSaving = false;
  bool _submitted = false;
  bool _allowPop = false;
  String? _bannerError;
  String? _serverNameError;
  String? _serverCnicError;
  String? _serverEmergencyError;

  @override
  void initState() {
    super.initState();
    final sessionUser = ref.read(authSessionProvider).user;
    final base = widget.initialProfile ??
        UserProfile(
          id: sessionUser?.id ?? '',
          fullName: sessionUser?.fullName ?? '',
          phone: sessionUser?.phone ?? '',
          email: sessionUser?.email,
          gender: sessionUser?.gender ?? 'MALE',
        );

    _initialName = base.fullName;
    _initialGender = base.gender.isNotEmpty ? base.gender.toUpperCase() : 'MALE';
    _initialDob = base.dateOfBirth;
    _initialCnic = base.cnicOrId;
    _initialEmergency = base.emergencyContact;

    _nameCtrl.text = _initialName;
    _gender = _initialGender;
    _dob = _initialDob;
    _cnicCtrl.text = _initialCnic;
    _emergencyCtrl.text = _initialEmergency;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cnicCtrl.dispose();
    _emergencyCtrl.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    return _nameCtrl.text.trim() != _initialName.trim() ||
        _gender != _initialGender ||
        _dob != _initialDob ||
        _cnicCtrl.text.trim() != _initialCnic.trim() ||
        _emergencyCtrl.text.trim() != _initialEmergency.trim();
  }

  String? _nameError(AppLocalizations l10n) {
    if (_serverNameError != null) return _serverNameError;
    if (!_submitted) return null;
    return Validators.isValidFullName(_nameCtrl.text)
        ? null
        : l10n.valEnterFullName;
  }

  String? _cnicError(AppLocalizations l10n) {
    if (_serverCnicError != null) return _serverCnicError;
    if (!_submitted) return null;
    final val = _cnicCtrl.text.trim();
    if (val.isEmpty) return null;
    return Validators.isValidCnicOrPassport(val) ? null : l10n.valInvalidCnic;
  }

  String? _emergencyError(AppLocalizations l10n) {
    if (_serverEmergencyError != null) return _serverEmergencyError;
    if (!_submitted) return null;
    final val = _emergencyCtrl.text.trim();
    if (val.isEmpty) return null;
    return Validators.isValidPhone(val) ? null : l10n.valInvalidEmergencyPhone;
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = _dob ?? DateTime(now.year - 25, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _dob = picked);
    }
  }

  Future<void> _handleBackOrCancel() async {
    if (!_hasUnsavedChanges) {
      _allowPop = true;
      if (context.canPop()) context.pop(false);
      return;
    }

    final l10n = context.l10n;
    final discard = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogDiscardTitle,
      body: l10n.dialogDiscardBody,
      confirmLabel: l10n.dialogDiscard,
      cancelLabel: l10n.dialogKeepEditing,
      isDestructive: true,
    );
    if (discard && mounted) {
      _allowPop = true;
      if (context.canPop()) context.pop(false);
    }
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    setState(() {
      _submitted = true;
      _bannerError = null;
      _serverNameError = null;
      _serverCnicError = null;
      _serverEmergencyError = null;
    });

    if (_nameError(l10n) != null ||
        _cnicError(l10n) != null ||
        _emergencyError(l10n) != null) {
      return;
    }

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isSaving = true);

    final res = await ref.read(updateProfileUseCaseProvider).call(
          fullName: _nameCtrl.text.trim(),
          gender: _gender,
          dateOfBirth: _dob,
          cnicOrId: _cnicCtrl.text.trim(),
          emergencyContact: _emergencyCtrl.text.trim(),
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    res.when(
      success: (updated) {
        ref.read(authSessionProvider.notifier).updateUserSummary(
              fullName: updated.fullName.isNotEmpty
                  ? updated.fullName
                  : _nameCtrl.text.trim(),
              gender: updated.gender.isNotEmpty ? updated.gender : _gender,
            );
        AppSnackbar.showSuccess(context, l10n.profileUpdatedSuccess);
        _allowPop = true;
        if (context.canPop()) {
          context.pop(true);
        }
      },
      failure: (failure) {
        setState(() {
          _serverNameError = failure.fieldError('full_name');
          _serverCnicError = failure.fieldError('cnic_id_number') ??
              failure.fieldError('cnic_or_id');
          _serverEmergencyError = failure.fieldError('emergency_contact');
          if (_serverNameError == null &&
              _serverCnicError == null &&
              _serverEmergencyError == null) {
            _bannerError = ErrorMessageMapper.resolve(failure, l10n);
          }
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_allowPop) {
          _handleBackOrCancel();
        }
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: l10n.editProfileTitle,
          onBackPressed: _handleBackOrCancel,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_bannerError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: safar.danger.withValues(alpha: 0.1),
                    borderRadius: AppRadii.control,
                    border: Border.all(
                      color: safar.danger.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _bannerError!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: safar.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: l10n.fullNameLabel,
                  errorText: _nameError(l10n),
                ),
                onChanged: (_) => setState(() => _serverNameError = null),
              ),
              const SizedBox(height: 16),
              GenderSelectorChips(
                selected: _gender,
                enabled: !_isSaving,
                onSelected: (g) => setState(() => _gender = g),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _isSaving ? null : _pickDob,
                borderRadius: AppRadii.control,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.dateOfBirthLabel,
                    suffixIcon: const Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(
                    _dob != null
                        ? DateTimeUtils.formatApiDate(_dob!)
                        : l10n.selectDatePrompt,
                    style: _dob != null
                        ? theme.textTheme.bodyLarge
                        : theme.textTheme.bodyLarge?.copyWith(
                            color: safar.mutedForeground,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _cnicCtrl,
                decoration: InputDecoration(
                  labelText: l10n.cnicIdLabel,
                  helperText: l10n.cnicHelper,
                  errorText: _cnicError(l10n),
                ),
                onChanged: (_) => setState(() => _serverCnicError = null),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emergencyCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.emergencyContactLabel,
                  hintText: l10n.phoneHint,
                  errorText: _emergencyError(l10n),
                ),
                onChanged: (_) => setState(() => _serverEmergencyError = null),
              ),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            12 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(top: BorderSide(color: safar.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PrimaryButton(
                label: l10n.saveChangesButton,
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _save,
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _isSaving ? null : _handleBackOrCancel,
                child: Text(l10n.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
