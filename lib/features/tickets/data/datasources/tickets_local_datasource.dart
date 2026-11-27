import 'package:bus_app/core/constants/app_constants.dart';
import 'package:bus_app/core/storage/preferences_service.dart';
import 'package:bus_app/features/tickets/data/models/ticket_model.dart';

abstract interface class TicketsLocalDataSource {
  Future<void> cacheTickets(String pnr, List<TicketModel> tickets);

  Future<List<TicketModel>> getCachedTickets(String pnr);
}

class TicketsLocalDataSourceImpl implements TicketsLocalDataSource {
  TicketsLocalDataSourceImpl(this._prefs);

  final PreferencesService _prefs;

  String _keyForPnr(String pnr) =>
      '${AppConstants.prefKeyCachedTicketsPrefix}${pnr.trim().toUpperCase()}';

  @override
  Future<void> cacheTickets(String pnr, List<TicketModel> tickets) async {
    if (pnr.trim().isEmpty) return;
    await _prefs.setJsonCache(
      _keyForPnr(pnr),
      tickets.map((t) => t.toJson()).toList(growable: false),
    );
  }

  @override
  Future<List<TicketModel>> getCachedTickets(String pnr) async {
    if (pnr.trim().isEmpty) return const [];
    final raw = _prefs.getJsonCache(_keyForPnr(pnr));
    if (raw == null) return const [];
    return TicketModel.parseList(raw, fallbackPnr: pnr);
  }
}
