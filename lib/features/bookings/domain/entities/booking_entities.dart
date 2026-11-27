import 'package:equatable/equatable.dart';
import 'package:bus_app/features/booking_wizard/domain/entities/booking_created.dart';

enum BookingListTab {
  all,
  upcoming,
  past,
  pending,
  cancelled,
}

/// Per-seat passenger & fare row inside [BookingDetail].
class BookingSeatDetail extends Equatable {
  const BookingSeatDetail({
    required this.seatId,
    required this.seatNumber,
    required this.passengerName,
    this.passengerGender = '',
    this.passengerAge,
    this.cnicOrId = '',
    this.status = 'ACTIVE',
    this.fare = 0,
    this.ticketNumber = '',
  });

  final String seatId;
  final String seatNumber;
  final String passengerName;
  final String passengerGender;
  final int? passengerAge;
  final String cnicOrId;
  final String status;
  final double fare;
  final String ticketNumber;

  bool get isActive {
    final normalized = status.trim().toUpperCase();
    return normalized != 'CANCELLED' && normalized != 'REFUNDED';
  }

  @override
  List<Object?> get props => [
        seatId,
        seatNumber,
        passengerName,
        passengerGender,
        passengerAge,
        cnicOrId,
        status,
        fare,
        ticketNumber,
      ];
}

/// Summary card entity for `SCR-040` My Bookings list.
class BookingSummary extends Equatable {
  const BookingSummary({
    required this.id,
    required this.pnr,
    required this.status,
    required this.netAmount,
    this.currency = 'PKR',
    this.routeName = '',
    this.originTerminal = '',
    this.originCity = '',
    this.destinationTerminal = '',
    this.destinationCity = '',
    this.departureTimeUtc,
    this.arrivalTimeUtc,
    this.seatNumbers = const [],
    this.expiresAtUtc,
    this.createdAtUtc,
  });

  final String id;
  final String pnr;
  final String status;
  final double netAmount;
  final String currency;
  final String routeName;
  final String originTerminal;
  final String originCity;
  final String destinationTerminal;
  final String destinationCity;
  final DateTime? departureTimeUtc;
  final DateTime? arrivalTimeUtc;
  final List<String> seatNumbers;
  final DateTime? expiresAtUtc;
  final DateTime? createdAtUtc;

  String get normalizedStatus => status.trim().toUpperCase();

  String get displayRoute {
    final from = originCity.isNotEmpty ? originCity : originTerminal;
    final to = destinationCity.isNotEmpty ? destinationCity : destinationTerminal;
    if (from.isNotEmpty && to.isNotEmpty) {
      return '$from → $to';
    }
    if (routeName.isNotEmpty) return routeName;
    return pnr;
  }

  bool matchesTab(BookingListTab tab, DateTime nowUtc) {
    final s = normalizedStatus;
    return switch (tab) {
      BookingListTab.all => true,
      BookingListTab.pending => s == 'PENDING' || s == 'INITIATED',
      BookingListTab.cancelled =>
        s == 'CANCELLED' || s == 'REFUNDED' || s == 'EXPIRED' || s == 'FAILED',
      BookingListTab.upcoming => (s == 'CONFIRMED' || s == 'PARTIALLY_CANCELLED') &&
          (departureTimeUtc == null || departureTimeUtc!.isAfter(nowUtc)),
      BookingListTab.past => s == 'COMPLETED' ||
          ((s == 'CONFIRMED' || s == 'PARTIALLY_CANCELLED') &&
              departureTimeUtc != null &&
              !departureTimeUtc!.isAfter(nowUtc)),
    };
  }

  @override
  List<Object?> get props => [
        id,
        pnr,
        status,
        netAmount,
        currency,
        routeName,
        originTerminal,
        originCity,
        destinationTerminal,
        destinationCity,
        departureTimeUtc,
        arrivalTimeUtc,
        seatNumbers,
        expiresAtUtc,
        createdAtUtc,
      ];
}

class PaginatedBookings extends Equatable {
  const PaginatedBookings({
    required this.bookings,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.hasNext,
  });

  final List<BookingSummary> bookings;
  final int page;
  final int pageSize;
  final int totalCount;
  final bool hasNext;

  @override
  List<Object?> get props => [bookings, page, pageSize, totalCount, hasNext];
}

/// Full booking detail entity for `SCR-041` & downstream `SCR-043`/`044`.
class BookingDetail extends Equatable {
  const BookingDetail({
    required this.id,
    required this.pnr,
    required this.status,
    required this.totalGrossFare,
    required this.discountAmount,
    required this.taxAmount,
    required this.serviceFee,
    required this.netAmount,
    this.currency = 'PKR',
    this.routeName = '',
    this.routeCode = '',
    this.originTerminal = '',
    this.originCity = '',
    this.destinationTerminal = '',
    this.destinationCity = '',
    this.departureTimeUtc,
    this.arrivalTimeUtc,
    this.busType = '',
    this.busRegistration = '',
    this.seats = const [],
    this.paymentMethod = 'STRIPE',
    this.paymentStatus = '',
    this.receiptNumber = '',
    this.paidAtUtc,
    this.expiresAtUtc,
    this.createdAtUtc,
    this.totalRefunded = 0,
  });

  final String id;
  final String pnr;
  final String status;
  final double totalGrossFare;
  final double discountAmount;
  final double taxAmount;
  final double serviceFee;
  final double netAmount;
  final String currency;
  final String routeName;
  final String routeCode;
  final String originTerminal;
  final String originCity;
  final String destinationTerminal;
  final String destinationCity;
  final DateTime? departureTimeUtc;
  final DateTime? arrivalTimeUtc;
  final String busType;
  final String busRegistration;
  final List<BookingSeatDetail> seats;
  final String paymentMethod;
  final String paymentStatus;
  final String receiptNumber;
  final DateTime? paidAtUtc;
  final DateTime? expiresAtUtc;
  final DateTime? createdAtUtc;
  final double totalRefunded;

  String get normalizedStatus => status.trim().toUpperCase();

  List<BookingSeatDetail> get activeSeats =>
      seats.where((s) => s.isActive).toList(growable: false);

  String get displayRoute {
    final from = originCity.isNotEmpty ? originCity : originTerminal;
    final to = destinationCity.isNotEmpty ? destinationCity : destinationTerminal;
    if (from.isNotEmpty && to.isNotEmpty) {
      return '$from → $to';
    }
    if (routeName.isNotEmpty) return routeName;
    return pnr;
  }

  bool hasDeparted(DateTime nowUtc) {
    final dep = departureTimeUtc;
    return dep != null && !dep.isAfter(nowUtc);
  }

  BookingCreated toBookingCreated() {
    return BookingCreated(
      id: id,
      pnr: pnr,
      status: status,
      totalGrossFare: totalGrossFare,
      discountAmount: discountAmount,
      taxAmount: taxAmount,
      serviceFee: serviceFee,
      netAmount: netAmount,
      expiresAtUtc: expiresAtUtc,
      routeLabel: displayRoute,
      seatNumbers: seats.map((s) => s.seatNumber).toList(growable: false),
      currency: currency,
    );
  }

  BookingSummary toSummary() {
    return BookingSummary(
      id: id,
      pnr: pnr,
      status: status,
      netAmount: netAmount,
      currency: currency,
      routeName: routeName,
      originTerminal: originTerminal,
      originCity: originCity,
      destinationTerminal: destinationTerminal,
      destinationCity: destinationCity,
      departureTimeUtc: departureTimeUtc,
      arrivalTimeUtc: arrivalTimeUtc,
      seatNumbers: seats.map((s) => s.seatNumber).toList(growable: false),
      expiresAtUtc: expiresAtUtc,
      createdAtUtc: createdAtUtc,
    );
  }

  @override
  List<Object?> get props => [
        id,
        pnr,
        status,
        totalGrossFare,
        discountAmount,
        taxAmount,
        serviceFee,
        netAmount,
        currency,
        routeName,
        routeCode,
        originTerminal,
        originCity,
        destinationTerminal,
        destinationCity,
        departureTimeUtc,
        arrivalTimeUtc,
        busType,
        busRegistration,
        seats,
        paymentMethod,
        paymentStatus,
        receiptNumber,
        paidAtUtc,
        expiresAtUtc,
        createdAtUtc,
        totalRefunded,
      ];
}
