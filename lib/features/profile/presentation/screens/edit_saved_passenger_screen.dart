import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/error/error_codes.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/theme/app_theme.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/profile/domain/entities/profile_entities.dart';
import 'package:bus_app/features/profile/presentation/providers/profile_provider.dart';
import 'package:bus_app/features/profile/presentation/widgets/gender_selector_chips.dart';

/// SCR-053: Add / Edit Saved Passenger (`POST` or `PATCH /api/accounts/saved-passengers/`).
class EditSavedPassengerScreen extends ConsumerStatefulWidget {
  const EditSavedPassengerScreen({
    super.key,
    this.existing,
  });

  final SavedPassenger? existing;

  @override
  ConsumerState<EditSavedPassengerScreen> createState() =>
      _EditSavedPassengerScreenState();
}

class _EditSavedPassengerScreenState
    extends ConsumerState<EditSavedPassengerScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _ageCtrl = TextEditingController();
  final TextEditingController _cnicCtrl = TextEditingController();

  late String _initialName;
  late String _initialGender;
  late String _initialAge;
  late String _initialCnic;

  late String _gender;
  bool _isSaving = false;
  bool _submitted = false;
  bool _allowPop = false;
  String? _bannerError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _initialName = p?.fullName ?? '';
    _initialGender =
        (p != null && p.gender.isNotEmpty) ? p.gender.toUpperCase() : 'MALE';
    _initialAge = p?.age != null ? p!.age.toString() : '';
    _initialCnic = p?.cnicOrId ?? '';

    _nameCtrl.text = _initialName;
    _gender = _initialGender;
    _ageCtrl.text = _initialAge;
    _cnicCtrl.text = _initialCnic;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _cnicCtrl.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges {
    return _nameCtrl.text.trim() != _initialName.trim() ||
        _gender != _initialGender ||
        _ageCtrl.text.trim() != _initialAge.trim() ||
        _cnicCtrl.text.trim() != _initialCnic.trim();
  }

  String? _nameError(AppLocalizations l10n) {
    if (!_submitted) return null;
    return Validators.isValidFullName(_nameCtrl.text)
        ? null
        : l10n.valEnterFullName;
  }

  String? _ageError(AppLocalizations l10n) {
    if (!_submitted) return null;
    return Validators.isValidAge(_ageCtrl.text) ? null : l10n.valAgeRange;
  }

  String? _cnicError(AppLocalizations l10n) {
    if (!_submitted) return null;
    final val = _cnicCtrl.text.trim();
    if (val.isEmpty) return null;
    return Validators.isValidCnicOrPassport(val) ? null : l10n.valInvalidCnic;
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
    });

    if (_nameError(l10n) != null ||
        _ageError(l10n) != null ||
        _cnicError(l10n) != null) {
      return;
    }

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() => _isSaving = true);
    final ageVal = _ageCtrl.text.trim().isEmpty
        ? null
        : int.tryParse(_ageCtrl.text.trim());

    final res = _isEditing
        ? await ref.read(updateSavedPassengerUseCaseProvider).call(
              id: widget.existing!.id,
              fullName: _nameCtrl.text.trim(),
              gender: _gender,
              age: ageVal,
              cnicOrId: _cnicCtrl.text.trim(),
            )
        : await ref.read(createSavedPassengerUseCaseProvider).call(
              fullName: _nameCtrl.text.trim(),
              gender: _gender,
              age: ageVal,
              cnicOrId: _cnicCtrl.text.trim(),
            );

    if (!mounted) return;
    setState(() => _isSaving = false);

    res.when(
      success: (_) {
        AppSnackbar.showSuccess(context, l10n.passengerSavedSuccess);
        _allowPop = true;
        if (context.canPop()) context.pop(true);
      },
      failure: (failure) {
        setState(() {
          _bannerError = ErrorMessageMapper.resolve(failure, l10n);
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
          title: _isEditing ? l10n.editPassengerTitle : l10n.addPassengerTitle,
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
              ),
              const SizedBox(height: 16),
              GenderSelectorChips(
                selected: _gender,
                enabled: !_isSaving,
                onSelected: (g) => setState(() => _gender = g),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.ageOptionalLabel,
                  errorText: _ageError(l10n),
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
          child: PrimaryButton(
            label: l10n.saveButton,
            isLoading: _isSaving,
            onPressed: _isSaving ? null : _save,
          ),
        ),
      ),
    );
  }
}
