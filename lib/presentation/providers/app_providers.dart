import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

final userProfileProvider = FutureProvider<UserProfile?>((ref) async {
  return ref.watch(authRepositoryProvider).currentProfile();
});

final availableTicketsProvider = FutureProvider<List<Ticket>>((ref) async {
  return ref.watch(ticketRepositoryProvider).fetchAvailableTickets();
});

final activeCampaignsProvider = FutureProvider<List<Campaign>>((ref) async {
  return ref.watch(campaignRepositoryProvider).fetchActiveCampaigns();
});

final userRewardsProvider = FutureProvider<List<UserReward>>((ref) async {
  return ref.watch(rewardRepositoryProvider).fetchUserRewards();
});

final scratchHistoryProvider =
    FutureProvider<List<ScratchHistoryItem>>((ref) async {
  return ref.watch(ticketRepositoryProvider).fetchHistory();
});

final partnersProvider = FutureProvider<List<Partner>>((ref) async {
  return ref.watch(rewardRepositoryProvider).fetchPartners();
});

class ScratchSession {
  const ScratchSession({
    required this.ticket,
    this.result,
    this.isDrawing = false,
    this.error,
  });

  final Ticket ticket;
  final ScratchResult? result;
  final bool isDrawing;
  final String? error;

  ScratchSession copyWith({
    ScratchResult? result,
    bool? isDrawing,
    String? error,
  }) {
    return ScratchSession(
      ticket: ticket,
      result: result ?? this.result,
      isDrawing: isDrawing ?? this.isDrawing,
      error: error,
    );
  }
}

class ScratchController extends StateNotifier<ScratchSession?> {
  ScratchController(this._tickets) : super(null);

  final TicketRepository _tickets;

  void start(Ticket ticket) {
    state = ScratchSession(ticket: ticket);
  }

  void clear() => state = null;

  /// Appelle le tirage serveur dès que le seuil de grattage est atteint.
  Future<void> revealSecurely() async {
    final current = state;
    if (current == null || current.result != null || current.isDrawing) return;

    state = current.copyWith(isDrawing: true, error: null);
    try {
      final result = await _tickets.scratchTicket(current.ticket.id);
      state = current.copyWith(isDrawing: false, result: result);
    } catch (e) {
      state = current.copyWith(
        isDrawing: false,
        error: e.toString(),
      );
    }
  }
}

final scratchControllerProvider =
    StateNotifierProvider<ScratchController, ScratchSession?>((ref) {
  return ScratchController(ref.watch(ticketRepositoryProvider));
});
