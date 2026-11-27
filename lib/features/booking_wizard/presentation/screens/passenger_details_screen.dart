import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:bus_app/core/l10n/app_localizations.dart';
import 'package:bus_app/core/network/connectivity_provider.dart';
import 'package:bus_app/core/router/app_routes.dart';
import 'package:bus_app/core/theme/app_typography.dart';
import 'package:bus_app/core/theme/safar_theme_extension.dart';
import 'package:bus_app/core/utils/currency_formatter.dart';
import 'package:bus_app/core/utils/validators.dart';
import 'package:bus_app/core/widgets/app_dialogs.dart';
import 'package:bus_app/core/widgets/app_snackbar.dart';
import 'package:bus_app/core/widgets/lock_countdown_banner.dart';
import 'package:bus_app/core/widgets/primary_button.dart';
import 'package:bus_app/core/widgets/safar_app_bar.dart';
import 'package:bus_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/seat_lock.dart';
import 'package:bus_app/features/booking_wizard/presentation/providers/booking_wizard_provider.dart';
import 'package:bus_app/features/booking_wizard/presentation/widgets/saved_passenger_picker_sheet.dart';
import 'package:bus_app/features/bootstrap/presentation/providers/bootstrap_provider.dart';
import 'package:bus_app/features/search/domain/entities/active_lock_summary.dart';
import 'package:bus_app/features/search/presentation/providers/search_provider.dart';

class _PassengerCardControllers {
  _PassengerCardControllers({
    required this.seat,
    String? initialName,
    String? initialGender,
  }) : name = TextEditingController(text: initialName ?? ''),
       age = TextEditingController(),
       cnic = TextEditingController(),
       gender = seat.isFemaleLocked
           ? 'FEMALE'
           : (initialGender ?? seat.assignedGender);

  final LockedSeat seat;
  final TextEditingController name;
  final TextEditingController age;
  final TextEditingController cnic;
  String gender;

  void dispose() {
    name.dispose();
    age.dispose();
    cnic.dispose();
  }
}

/// SCR-031: Passenger Details & Coupon validation screen (Step 2 of 3).
class PassengerDetailsScreen extends ConsumerStatefulWidget {
  const PassengerDetailsScreen({super.key, this.resumedLock});

  final ActiveLockSummary? resumedLock;

  @override
  ConsumerState<PassengerDetailsScreen> createState() =>
      _PassengerDetailsScreenState();
}

class _PassengerDetailsScreenState
    extends ConsumerState<PassengerDetailsScreen> {
  final _contactNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  final _contactEmailCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();

  final List<_PassengerCardControllers> _passengerCards = [];
  bool _initialized = false;
  bool _submitted = false;
  bool _isSubmitting = false;
  bool _isValidatingCoupon = false;
  bool _isUnlocking = false;

  CouponQuote? _appliedCoupon;
  String? _couponError;
  String? _submitErrorBanner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initForm());
  }

  void _initForm() {
    if (_initialized || !mounted) return;

    final session = ref.read(authSessionProvider);
    if (!session.isAuthenticated) {
      context.go(
        AppRoutes.login,
        extra: const LoginRouteArgs(returnTo: AppRoutes.passengerDetails),
      );
      return;
    }

    if (widget.resumedLock != null) {
      ref
          .read(bookingWizardProvider.notifier)
          .resumeFromActiveLock(widget.resumedLock!);
    }

    final user = session.user;
    if (user != null) {
      _contactNameCtrl.text = user.fullName;
      _contactPhoneCtrl.text = user.phone;
      if (user.email != null) _contactEmailCtrl.text = user.email!;
    }

    final lock = ref.read(bookingWizardProvider).seatLock;
    if (lock != null) {
      for (var i = 0; i < lock.lockedSeats.length; i++) {
        _passengerCards.add(
          _PassengerCardControllers(
            seat: lock.lockedSeats[i],
            // Pre-fill first seat convenience name? Keep blank per spec ("empty passenger cards")
          ),
        );
      }
    }

    setState(() => _initialized = true);
  }

  @override
  void dispose() {
    _contactNameCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _contactEmailCtrl.dispose();
    _promoCtrl.dispose();
    for (final c in _passengerCards) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _onHoldExpired() async {
    if (!mounted) return;
    final l10n = context.l10n;
    ref.read(bookingWizardProvider.notifier).clearSeatLockOnly();
    ref.read(activeLockProvider.notifier).clear();

    await AppDialogs.showBlockingNotice(
      context,
      title: l10n.dialogHoldExpiredTitle,
      body: l10n.dialogHoldExpiredBody,
      buttonLabel: l10n.dialogSelectSeatsAgain,
    );

    if (!mounted) return;
    if (ref.read(bookingWizardProvider).trip != null) {
      context.go(AppRoutes.seatSelection);
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _confirmUnlockAndBack() async {
    final lock = ref.read(bookingWizardProvider).seatLock;
    if (lock == null) {
      if (context.canPop()) context.pop();
      return;
    }

    final l10n = context.l10n;
    final release = await AppDialogs.showConfirmation(
      context,
      title: l10n.dialogReleaseSeatsTitle,
      body: l10n.dialogReleaseSeatsBody,
      confirmLabel: l10n.dialogRelease,
      cancelLabel: l10n.dialogKeepSeats,
      isDestructive: true,
    );

    if (!release || !mounted) return;

    setState(() => _isUnlocking = true);
    await ref.read(unlockSeatsUseCaseProvider).call(lock.lockToken);
    ref.read(bookingWizardProvider.notifier).clearSeatLockOnly();
    ref.read(activeLockProvider.notifier).clear();
    if (!mounted) return;
    setState(() => _isUnlocking = false);

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.seatSelection);
    }
  }

  Future<void> _fillFromSavedPassenger(_PassengerCardControllers card) async {
    final picked = await showSavedPassengerPickerSheet(context);
    if (picked == null || !mounted) return;

    setState(() {
      card.name.text = picked.fullName;
      if (picked.age != null) {
        card.age.text = picked.age.toString();
      }
      if (picked.cnicOrId.isNotEmpty) {
        card.cnic.text = picked.cnicOrId;
      }
    });
  }

  Future<void> _applyCoupon() async {
    final l10n = context.l10n;
    final code = _promoCtrl.text.trim().toUpperCase();
    final lock = ref.read(bookingWizardProvider).seatLock;
    if (code.isEmpty || lock == null) return;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    setState(() {
      _isValidatingCoupon = true;
      _couponError = null;
    });

    final res = await ref
        .read(validateCouponUseCaseProvider)
        .call(
          code: code,
          grossAmount: lock.grossFare,
          passengerPhone: _contactPhoneCtrl.text.trim(),
        );

    if (!mounted) return;
    setState(() => _isValidatingCoupon = false);

    res.when(
      success: (quote) {
        setState(() {
          _appliedCoupon = quote;
          _couponError = null;
        });
      },
      failure: (failure) {
        setState(() {
          _appliedCoupon = null;
          _couponError = failure.message.isNotEmpty
              ? failure.message
              : l10n.errorInvalidCoupon;
        });
      },
    );
  }

  bool _isFormValid(bool cnicRequired) {
    if (!Validators.isValidFullName(_contactNameCtrl.text)) return false;
    if (!Validators.isValidPhone(_contactPhoneCtrl.text)) return false;
    final email = _contactEmailCtrl.text.trim();
    if (email.isNotEmpty && !Validators.isValidEmail(email)) return false;

    if (_passengerCards.isEmpty) return false;
    for (final c in _passengerCards) {
      if (!Validators.isValidFullName(c.name.text)) return false;
      if (!Validators.isValidAge(c.age.text)) return false;
      final idVal = c.cnic.text.trim();
      if (cnicRequired && idVal.isEmpty) return false;
      if (idVal.isNotEmpty && !Validators.isValidCnicOrPassport(idVal)) {
        return false;
      }
    }
    return true;
  }

  Future<void> _submitBooking() async {
    final l10n = context.l10n;
    final config = ref.read(appConfigProvider);
    setState(() {
      _submitted = true;
      _submitErrorBanner = null;
    });

    if (!_isFormValid(config.cnicRequired)) return;

    if (!ref.read(isOnlineProvider)) {
      AppSnackbar.showError(context, l10n.errorOffline);
      return;
    }

    final lock = ref.read(bookingWizardProvider).seatLock;
    if (lock == null) {
      await _onHoldExpired();
      return;
    }

    setState(() => _isSubmitting = true);

    final passengers = _passengerCards
        .map((c) {
          final ageStr = c.age.text.trim();
          return PassengerInput(
            seatId: c.seat.seatId,
            passengerName: c.name.text.trim(),
            gender: c.gender,
            age: ageStr.isEmpty ? null : int.tryParse(ageStr),
            cnicOrId: c.cnic.text.trim(),
          );
        })
        .toList(growable: false);

    final res = await ref
        .read(createBookingUseCaseProvider)
        .call(
          tripId: lock.tripId,
          lockToken: lock.lockToken,
          fromStopId: lock.fromStopId,
          toStopId: lock.toStopId,
          passengerName: _contactNameCtrl.text.trim(),
          passengerPhone: _contactPhoneCtrl.text.trim(),
          passengerEmail: _contactEmailCtrl.text.trim(),
          couponCode: _appliedCoupon?.code,
          passengers: passengers,
          routeLabel: lock.routeLabel,
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    res.when(
      success: (created) {
        ref.read(bookingWizardProvider.notifier).setCreatedBooking(created);
        ref.read(activeLockProvider.notifier).clear();
        context.push(AppRoutes.payment, extra: created);
      },
      failure: (failure) async {
        final code = (failure.code ?? '').toUpperCase();
        if (code == 'LOCK_EXPIRED' || code == 'SEAT_LOCK_EXPIRED') {
          await _onHoldExpired();
          return;
        }
        setState(() {
          _submitErrorBanner = failure.message.isNotEmpty
              ? failure.message
              : l10n.couldntCreateBooking;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final config = ref.watch(appConfigProvider);
    final lock = ref.watch(bookingWizardProvider).seatLock;

    final gross = lock?.grossFare ?? 0;
    final discount = _appliedCoupon?.discountAmount ?? 0;
    final previewTax =
        _appliedCoupon?.projectedTaxAmount ??
        ((gross - discount).clamp(0, double.infinity) *
            config.taxRatePercentage /
            100.0);
    final previewFee =
        _appliedCoupon?.projectedServiceFee ??
        (gross > 0 ? config.serviceFeeFixed : 0.0);
    final previewTotal =
        _appliedCoupon?.projectedNetPayable ??
        ((gross - discount).clamp(0, double.infinity) +
            previewTax +
            previewFee);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isUnlocking) _confirmUnlockAndBack();
      },
      child: Scaffold(
        appBar: SafarAppBar(
          title: l10n.passengerDetailsTitle,
          subtitle: l10n.step2Of3,
          onBackPressed: _isUnlocking ? null : _confirmUnlockAndBack,
        ),
        body: Column(
          children: [
            if (lock != null)
              LockCountdownBanner(
                lockedUntilUtc: lock.lockedUntilUtc,
                onExpired: _onHoldExpired,
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_submitErrorBanner != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: safar.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: safar.danger.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        _submitErrorBanner!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: safar.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Primary Contact Section
                  Text(
                    l10n.primaryContactHeading,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextField(
                            controller: _contactNameCtrl,
                            enabled: !_isSubmitting,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: l10n.fullNameLabel,
                              errorText:
                                  _submitted &&
                                      !Validators.isValidFullName(
                                        _contactNameCtrl.text,
                                      )
                                  ? l10n.valContactName
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _contactPhoneCtrl,
                            enabled: !_isSubmitting,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.phoneLabel,
                              errorText:
                                  _submitted &&
                                      !Validators.isValidPhone(
                                        _contactPhoneCtrl.text,
                                      )
                                  ? l10n.valContactPhone
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _contactEmailCtrl,
                            enabled: !_isSubmitting,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: l10n.emailOptionalLabel,
                              errorText:
                                  _submitted &&
                                      _contactEmailCtrl.text
                                          .trim()
                                          .isNotEmpty &&
                                      !Validators.isValidEmail(
                                        _contactEmailCtrl.text,
                                      )
                                  ? l10n.valInvalidEmail
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Per-Seat Passenger Cards
                  ..._passengerCards.map((card) {
                    final ageText = card.age.text.trim();
                    final cnicText = card.cnic.text.trim();
                    final cnicError = !_submitted
                        ? null
                        : (config.cnicRequired && cnicText.isEmpty) ||
                              (cnicText.isNotEmpty &&
                                  !Validators.isValidCnicOrPassport(cnicText))
                        ? l10n.valInvalidCnic
                        : null;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${l10n.seatTitlePrefix} ${card.seat.seatNumber}',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => _fillFromSavedPassenger(card),
                                    icon: const Icon(
                                      Icons.person_search_outlined,
                                      size: 18,
                                    ),
                                    label: Text(l10n.fillFromSavedPassenger),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: card.name,
                                enabled: !_isSubmitting,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: l10n.fullNameLabel,
                                  errorText:
                                      _submitted &&
                                          !Validators.isValidFullName(
                                            card.name.text,
                                          )
                                      ? l10n.valPassengerName
                                      : null,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    '${l10n.genderLabel}:',
                                    style: theme.textTheme.labelMedium,
                                  ),
                                  const SizedBox(width: 8),
                                  _ReadOnlyGenderBadge(gender: card.gender),
                                ],
                              ),
                              if (card.seat.isFemaleLocked) ...[
                                const SizedBox(height: 4),
                                Text(
                                  l10n.femaleLockedHelper,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: safar.ladiesBorder,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              TextField(
                                controller: card.age,
                                enabled: !_isSubmitting,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: l10n.ageOptionalLabel,
                                  errorText:
                                      _submitted &&
                                          !Validators.isValidAge(ageText)
                                      ? l10n.valAgeRange
                                      : null,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: card.cnic,
                                enabled: !_isSubmitting,
                                decoration: InputDecoration(
                                  labelText: l10n.cnicIdLabel,
                                  helperText: l10n.cnicHelper,
                                  errorText: cnicError,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  // Promo Code Section
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _promoCtrl,
                                  enabled:
                                      !_isSubmitting && !_isValidatingCoupon,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: InputDecoration(
                                    labelText: l10n.promoCodeLabel,
                                    hintText: l10n.promoHelper,
                                    errorText: _couponError,
                                  ),
                                  onChanged: (_) => setState(() {
                                    if (_couponError != null) {
                                      _couponError = null;
                                    }
                                  }),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 52,
                                child: OutlinedButton(
                                  onPressed:
                                      (_isSubmitting ||
                                          _isValidatingCoupon ||
                                          _promoCtrl.text.trim().isEmpty)
                                      ? null
                                      : _applyCoupon,
                                  child: _isValidatingCoupon
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(l10n.apply),
                                ),
                              ),
                            ],
                          ),
                          if (_appliedCoupon != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 18,
                                  color: safar.statusSuccess,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${l10n.promoAppliedPrefix} ${_appliedCoupon!.code} ${l10n.promoAppliedSuffix}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: safar.statusSuccess,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(() {
                                    _appliedCoupon = null;
                                    _promoCtrl.clear();
                                  }),
                                  child: Text(l10n.removeButton),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Fare Summary Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.fareSummaryHeading,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          _FareRow(
                            label: l10n.fareLabel,
                            value: CurrencyFormatter.formatPkr(
                              gross,
                              currency: config.currency,
                            ),
                          ),
                          if (discount > 0)
                            _FareRow(
                              label: l10n.discountLabel,
                              value:
                                  '-${CurrencyFormatter.formatPkr(discount, currency: config.currency)}',
                              valueColor: safar.statusSuccess,
                            ),
                          _FareRow(
                            label:
                                '${l10n.taxLabel} (${config.taxRatePercentage.toStringAsFixed(0)}%)',
                            value: CurrencyFormatter.formatPkr(
                              previewTax,
                              currency: config.currency,
                            ),
                          ),
                          _FareRow(
                            label: l10n.serviceFeeLabel,
                            value: CurrencyFormatter.formatPkr(
                              previewFee,
                              currency: config.currency,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Divider(color: safar.border),
                          const SizedBox(height: 8),
                          _FareRow(
                            label: l10n.totalLabel,
                            value: CurrencyFormatter.formatPkr(
                              previewTotal,
                              currency: config.currency,
                            ),
                            isTotal: true,
                            valueColor: theme.colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            border: Border(top: BorderSide(color: safar.border)),
          ),
          child: SafeArea(
            top: false,
            child: PrimaryButton(
              label: l10n.confirmProceedPayment,
              isLoading: _isSubmitting,
              onPressed: _submitBooking,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyGenderBadge extends StatelessWidget {
  const _ReadOnlyGenderBadge({required this.gender});

  final String gender;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final safar = context.safarColors;
    final upper = gender.toUpperCase();
    final isFemale = upper == 'FEMALE';

    final label = switch (upper) {
      'FEMALE' => l10n.genderFemale,
      'OTHER' => l10n.genderOther,
      _ => l10n.genderMale,
    };

    final icon = switch (upper) {
      'FEMALE' => Icons.female_rounded,
      'OTHER' => Icons.transgender_rounded,
      _ => Icons.male_rounded,
    };

    final bgColor = isFemale ? safar.ladiesFill : safar.secondarySurface;
    final borderColor = isFemale ? safar.ladiesBorder : safar.border;
    final fgColor = isFemale ? safar.ladiesBorder : theme.colorScheme.onSurface;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FareRow extends StatelessWidget {
  const _FareRow({
    required this.label,
    required this.value,
    this.isTotal = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isTotal;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isTotal
                ? theme.textTheme.titleMedium
                : theme.textTheme.bodyMedium,
          ),
          Text(
            value,
            style: AppTypography.mono(
              fontSize: isTotal ? 17 : 14,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
