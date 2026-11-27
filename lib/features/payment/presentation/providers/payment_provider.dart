import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/payment/data/datasources/payment_local_datasource.dart';
import 'package:bus_app/features/payment/data/datasources/payment_remote_datasource.dart';
import 'package:bus_app/features/payment/data/repositories/payment_repository_impl.dart';
import 'package:bus_app/features/payment/domain/repositories/payment_repository.dart';
import 'package:bus_app/features/payment/domain/usecases/payment_usecases.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final paymentRemoteDataSourceProvider = Provider<PaymentRemoteDataSource>(
  (ref) => PaymentRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final paymentLocalDataSourceProvider = Provider<PaymentLocalDataSource>(
  (ref) => PaymentLocalDataSourceImpl(ref.watch(preferencesServiceProvider)),
);

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepositoryImpl(
    ref.watch(paymentRemoteDataSourceProvider),
    ref.watch(paymentLocalDataSourceProvider),
  ),
);

final initiatePaymentUseCaseProvider = Provider<InitiatePaymentUseCase>(
  (ref) => InitiatePaymentUseCase(ref.watch(paymentRepositoryProvider)),
);

final verifyStripeSessionUseCaseProvider = Provider<VerifyStripeSessionUseCase>(
  (ref) => VerifyStripeSessionUseCase(ref.watch(paymentRepositoryProvider)),
);

final confirmMockPaymentUseCaseProvider = Provider<ConfirmMockPaymentUseCase>(
  (ref) => ConfirmMockPaymentUseCase(ref.watch(paymentRepositoryProvider)),
);

final getBookingPaymentStatusUseCaseProvider =
    Provider<GetBookingPaymentStatusUseCase>(
  (ref) => GetBookingPaymentStatusUseCase(ref.watch(paymentRepositoryProvider)),
);

final getPaymentsByBookingUseCaseProvider = Provider<GetPaymentsByBookingUseCase>(
  (ref) => GetPaymentsByBookingUseCase(ref.watch(paymentRepositoryProvider)),
);

final getPaymentReceiptUseCaseProvider = Provider<GetPaymentReceiptUseCase>(
  (ref) => GetPaymentReceiptUseCase(ref.watch(paymentRepositoryProvider)),
);

final cancelPendingBookingUseCaseProvider = Provider<CancelPendingBookingUseCase>(
  (ref) => CancelPendingBookingUseCase(ref.watch(paymentRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Hosted Checkout Launcher & Polling Timings (Injectable for Tests)
// -----------------------------------------------------------------------------

abstract interface class CheckoutUrlLauncher {
  Future<bool> launchCheckoutUrl(String url);
}

class DeviceCheckoutUrlLauncher implements CheckoutUrlLauncher {
  const DeviceCheckoutUrlLauncher();

  @override
  Future<bool> launchCheckoutUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) return false;
    try {
      final launchedInApp = await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
      if (launchedInApp) return true;
    } catch (_) {
      // Fallback to external browser below.
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

final checkoutUrlLauncherProvider = Provider<CheckoutUrlLauncher>(
  (ref) => const DeviceCheckoutUrlLauncher(),
);

final paymentPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: AppConstants.paymentPollIntervalSeconds),
);

final paymentPollTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: AppConstants.paymentPollTimeoutSeconds),
);
