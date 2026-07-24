import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/lottery_repository.dart';
import '../../data/repositories/repositories.dart';
import 'auth_provider.dart';

final userProfileProvider = FutureProvider<UserProfile?>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(authRepositoryProvider).currentProfile();
});

final availableTicketsProvider = FutureProvider<List<Ticket>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(ticketRepositoryProvider).fetchAvailableTickets();
});

final activeCampaignsProvider = FutureProvider<List<Campaign>>((ref) async {
  return ref.watch(campaignRepositoryProvider).fetchActiveCampaigns();
});

final userRewardsProvider = FutureProvider<List<UserReward>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(rewardRepositoryProvider).fetchUserRewards();
});

final scratchHistoryProvider =
    FutureProvider<List<ScratchHistoryItem>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(ticketRepositoryProvider).fetchHistory();
});

final partnersProvider = FutureProvider<List<Partner>>((ref) async {
  return ref.watch(rewardRepositoryProvider).fetchPartners();
});

final catalogProvider = FutureProvider<List<CatalogItem>>((ref) async {
  return ref.watch(rewardRepositoryProvider).fetchCatalog();
});

final withdrawalsProvider =
    FutureProvider<List<WithdrawalRequest>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(rewardRepositoryProvider).fetchWithdrawals();
});

final pendingWithdrawalsAdminProvider =
    FutureProvider<List<WithdrawalRequest>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(rewardRepositoryProvider).fetchPendingWithdrawalsAdmin();
});

final transactionsProvider =
    FutureProvider<List<WalletTransaction>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(rewardRepositoryProvider).fetchTransactions();
});

final paymentsProvider = FutureProvider<List<PaymentIntent>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(paymentRepositoryProvider).fetchPayments();
});

final leaderboardProvider =
    FutureProvider<List<LeaderboardEntry>>((ref) async {
  return ref.watch(socialRepositoryProvider).fetchLeaderboard();
});

final myCompaniesProvider = FutureProvider<List<Company>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(companyRepositoryProvider).fetchMyCompanies();
});

final lotteryGamesProvider = FutureProvider<List<LotteryGame>>((ref) async {
  return ref.watch(lotteryRepositoryProvider).fetchGames();
});

final purchasesProvider = FutureProvider<List<TicketPurchase>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(lotteryRepositoryProvider).fetchPurchases();
});

final ledgerProvider = FutureProvider<List<WalletLedgerEntry>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(lotteryRepositoryProvider).fetchLedger();
});

final pendingKycAdminProvider =
    FutureProvider<List<KycSubmission>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(lotteryRepositoryProvider).fetchPendingKycAdmin();
});

final fraudEventsProvider = FutureProvider<List<FraudEvent>>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(lotteryRepositoryProvider).fetchFraudEvents();
});

final financialReportProvider = FutureProvider<FinancialReport>((ref) async {
  ref.watch(authControllerProvider);
  return ref.watch(lotteryRepositoryProvider).financialReport();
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

  Future<void> revealSecurely() async {
    final current = state;
    if (current == null || current.result != null || current.isDrawing) return;

    state = current.copyWith(isDrawing: true, error: null);
    try {
      final result = await _tickets.scratchTicket(current.ticket.id);
      state = current.copyWith(isDrawing: false, result: result);
    } catch (e) {
      state = current.copyWith(isDrawing: false, error: e.toString());
    }
  }
}

final scratchControllerProvider =
    StateNotifierProvider<ScratchController, ScratchSession?>((ref) {
  return ScratchController(ref.watch(ticketRepositoryProvider));
});
