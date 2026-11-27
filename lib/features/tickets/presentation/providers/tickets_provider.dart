import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:share_plus/share_plus.dart';
import 'package:bus_app/core/error/failures.dart';
import 'package:bus_app/core/error/result.dart';
import 'package:bus_app/core/network/dio_client.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/tickets/data/datasources/tickets_local_datasource.dart';
import 'package:bus_app/features/tickets/data/datasources/tickets_remote_datasource.dart';
import 'package:bus_app/features/tickets/data/repositories/tickets_repository_impl.dart';
import 'package:bus_app/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:bus_app/features/tickets/domain/usecases/tickets_usecases.dart';

// -----------------------------------------------------------------------------
// Dependency Injection Providers
// -----------------------------------------------------------------------------

final ticketsRemoteDataSourceProvider = Provider<TicketsRemoteDataSource>(
  (ref) => TicketsRemoteDataSourceImpl(ref.watch(dioProvider)),
);

final ticketsLocalDataSourceProvider = Provider<TicketsLocalDataSource>(
  (ref) => TicketsLocalDataSourceImpl(ref.watch(preferencesServiceProvider)),
);

final ticketsRepositoryProvider = Provider<TicketsRepository>(
  (ref) => TicketsRepositoryImpl(
    ref.watch(ticketsRemoteDataSourceProvider),
    ref.watch(ticketsLocalDataSourceProvider),
  ),
);

final getTicketsByBookingUseCaseProvider = Provider<GetTicketsByBookingUseCase>(
  (ref) => GetTicketsByBookingUseCase(ref.watch(ticketsRepositoryProvider)),
);

final downloadTicketPdfUseCaseProvider = Provider<DownloadTicketPdfUseCase>(
  (ref) => DownloadTicketPdfUseCase(ref.watch(ticketsRepositoryProvider)),
);

final getCachedTicketsUseCaseProvider = Provider<GetCachedTicketsUseCase>(
  (ref) => GetCachedTicketsUseCase(ref.watch(ticketsRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Authenticated PDF Download & Share/Open Helper
// -----------------------------------------------------------------------------

/// Downloads an authenticated PDF boarding pass (`GET /api/tickets/{no}/pdf/`)
/// into temporary storage and hands it to the platform share/viewer sheet.
abstract interface class PdfPassExporter {
  Future<Result<String>> exportAndShare(String ticketNumber);
}

class DevicePdfPassExporter implements PdfPassExporter {
  DevicePdfPassExporter(this._downloadUseCase);

  final DownloadTicketPdfUseCase _downloadUseCase;

  @override
  Future<Result<String>> exportAndShare(String ticketNumber) async {
    final res = await _downloadUseCase(ticketNumber);
    return res.when(
      success: (bytes) async {
        try {
          final safeNo = ticketNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
          final tempDir = await getTemporaryDirectory();
          final file = File('${tempDir.path}/SafarLine_$safeNo.pdf');
          await file.writeAsBytes(bytes, flush: true);

          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile(
                  file.path,
                  mimeType: 'application/pdf',
                  name: 'SafarLine_$safeNo.pdf',
                ),
              ],
              subject: 'SafarLine Boarding Pass ($ticketNumber)',
            ),
          );
          return Result.success(file.path);
        } catch (e) {
          return Result.failure(Failure.fromException(e));
        }
      },
      failure: (failure) => Result.failure(failure),
    );
  }
}

final pdfPassExporterProvider = Provider<PdfPassExporter>(
  (ref) => DevicePdfPassExporter(ref.watch(downloadTicketPdfUseCaseProvider)),
);

// -----------------------------------------------------------------------------
// QR Screen Brightness Controller (SCR-042)
// -----------------------------------------------------------------------------

abstract interface class QrScreenBrightnessController {
  Future<void> setMaxBrightness();
  Future<void> restoreBrightness();
}

class DeviceQrScreenBrightnessController
    implements QrScreenBrightnessController {
  const DeviceQrScreenBrightnessController();

  @override
  Future<void> setMaxBrightness() async {
    try {
      await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
    } catch (_) {
      // Safe no-op on unsupported desktops/tests.
    }
  }

  @override
  Future<void> restoreBrightness() async {
    try {
      await ScreenBrightness.instance.resetApplicationScreenBrightness();
    } catch (_) {
      // Safe no-op on unsupported desktops/tests.
    }
  }
}

final qrScreenBrightnessProvider = Provider<QrScreenBrightnessController>(
  (ref) => const DeviceQrScreenBrightnessController(),
);
