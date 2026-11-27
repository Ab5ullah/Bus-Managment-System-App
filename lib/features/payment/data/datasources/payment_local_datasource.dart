import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/payment/domain/entities/payment_entities.dart';

abstract interface class PaymentLocalDataSource {
  Future<void> savePendingCheckout({
    required String pnr,
    required String sessionId,
  });

  PendingCheckoutContext? getPendingCheckout();

  Future<void> clearPendingCheckout();
}

class PaymentLocalDataSourceImpl implements PaymentLocalDataSource {
  PaymentLocalDataSourceImpl(this._prefs);

  static const String _prefKeyPendingCheckout = 'safarline_pending_checkout';

  final PreferencesService _prefs;

  @override
  Future<void> savePendingCheckout({
    required String pnr,
    required String sessionId,
  }) async {
    if (pnr.trim().isEmpty) return;
    await _prefs.setJsonCache(_prefKeyPendingCheckout, {
      'pnr': pnr.trim(),
      'session_id': sessionId.trim(),
    });
  }

  @override
  PendingCheckoutContext? getPendingCheckout() {
    final raw = _prefs.getJsonCache(_prefKeyPendingCheckout);
    if (raw is! Map<String, dynamic>) return null;
    final pnr = (raw['pnr'] ?? '').toString().trim();
    if (pnr.isEmpty) return null;
    return PendingCheckoutContext(
      pnr: pnr,
      sessionId: (raw['session_id'] ?? '').toString().trim(),
    );
  }

  @override
  Future<void> clearPendingCheckout() {
    return _prefs.setJsonCache(_prefKeyPendingCheckout, const <String, dynamic>{});
  }
}
