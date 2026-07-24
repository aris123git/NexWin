import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../datasources/demo_data.dart';
import '../models/models.dart';
import 'repositories.dart';

final lotteryRepositoryProvider = Provider<LotteryRepository>((ref) {
  return LotteryRepository(ref.watch(supabaseClientProvider));
});

/// Loterie numérique : achat, portefeuille, KYC, fraude, rapports.
class LotteryRepository {
  LotteryRepository(this._client);

  final SupabaseClient? _client;

  Future<List<LotteryGame>> fetchGames() async {
    if (Env.demoMode || _client == null) return DemoData.lotteryGames;

    final rows = await _client
        .from('lottery_games')
        .select()
        .eq('is_active', true)
        .order('ticket_price_xof');

    return (rows as List)
        .map((e) => LotteryGame.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<PurchaseResult> purchaseTickets({
    required String gameId,
    required int quantity,
    required String provider,
    String? phone,
  }) async {
    if (quantity < 1 || quantity > AppConstants.maxTicketsPerPurchase) {
      throw const AppFailure('Quantité invalide');
    }

    if (Env.demoMode || _client == null) {
      final game = DemoData.lotteryGames.firstWhere((g) => g.id == gameId);
      final total = game.ticketPriceXof * quantity;

      if (DemoData.user.dailySpendDateAwareSpend + total >
          AppConstants.dailySpendLimitXof) {
        throw const AppFailure('Limite de dépense journalière atteinte');
      }

      final ids = <String>[];
      for (var i = 0; i < quantity; i++) {
        final id = const Uuid().v4();
        ids.add(id);
        DemoData.availableTickets = [
          ...DemoData.availableTickets,
          Ticket(
            id: id,
            campaignId: game.campaignId ?? 'camp-orange',
            userId: DemoData.user.id,
            code: 'SW-L-${DateTime.now().millisecondsSinceEpoch + i}',
            status: TicketStatus.assigned,
            campaignTitle: game.title,
            companyName: 'ScratchWin Loterie',
            assignedAt: DateTime.now(),
            expiresAt: DateTime.now().add(const Duration(days: 30)),
          ),
        ];
      }

      DemoData.user = DemoData.user.copyWith(
        ticketsAvailable: DemoData.user.ticketsAvailable + quantity,
        totalSpentXof: DemoData.user.totalSpentXof + total,
        phoneVerified: true,
      );

      final purchase = TicketPurchase(
        id: const Uuid().v4(),
        userId: DemoData.user.id,
        gameId: gameId,
        quantity: quantity,
        unitPriceXof: game.ticketPriceXof,
        totalXof: total,
        provider: provider,
        status: 'completed',
        ticketIds: ids,
        gameTitle: game.title,
        createdAt: DateTime.now(),
      );
      DemoData.purchases = [purchase, ...DemoData.purchases];
      DemoData.ledger = [
        WalletLedgerEntry(
          id: const Uuid().v4(),
          entryType: 'ticket_purchase',
          direction: 'debit',
          amountXof: total,
          balanceAfter: DemoData.user.walletBalanceXof,
          description: 'Achat $quantity ticket(s) · ${game.title}',
          createdAt: DateTime.now(),
        ),
        ...DemoData.ledger,
      ];

      return PurchaseResult(
        purchaseId: purchase.id,
        quantity: quantity,
        totalXof: total,
        ticketIds: ids,
        externalRef: 'SWLOT-DEMO-${purchase.id.substring(0, 8)}',
        message: '$quantity ticket(s) générés et prêts à gratter',
      );
    }

    final response = await _client.functions.invoke(
      'purchase-tickets',
      body: {
        'game_id': gameId,
        'quantity': quantity,
        'provider': provider,
        'phone': phone,
        'platform': 'flutter',
        'app_version': '1.0.0',
      },
    );

    if (response.status != 200) {
      final error = response.data is Map
          ? (response.data as Map)['error']?.toString()
          : null;
      throw AppFailure(error ?? 'Achat impossible', code: 'purchase_failed');
    }

    return PurchaseResult.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<List<TicketPurchase>> fetchPurchases() async {
    if (Env.demoMode || _client == null) return DemoData.purchases;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('ticket_purchases')
        .select('*, lottery_games(title)')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (rows as List).map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      final games = map['lottery_games'];
      if (games is Map) map['game_title'] = games['title'];
      return TicketPurchase.fromJson(map);
    }).toList();
  }

  Future<List<WalletLedgerEntry>> fetchLedger() async {
    if (Env.demoMode || _client == null) return DemoData.ledger;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('wallet_ledger')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(50);

    return (rows as List)
        .map((e) =>
            WalletLedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<WithdrawalRequest> requestCashWithdrawal({
    required int amountXof,
    required String provider,
    required String destination,
    String destinationType = 'mobile_money',
  }) async {
    if (Env.demoMode || _client == null) {
      if (amountXof < AppConstants.minCashWithdrawalXof) {
        throw const AppFailure('Retrait minimum 500 F CFA');
      }
      if (!DemoData.user.isKycVerified) {
        throw const AppFailure('KYC requis pour retirer', code: 'KYC_REQUIRED');
      }
      if (DemoData.user.walletBalanceXof < amountXof) {
        throw const AppFailure('Solde insuffisant');
      }
      DemoData.user = DemoData.user.copyWith(
        walletBalanceXof: DemoData.user.walletBalanceXof - amountXof,
      );
      final req = WithdrawalRequest(
        id: const Uuid().v4(),
        userId: DemoData.user.id,
        amountPoints: amountXof,
        amountXof: amountXof,
        provider: provider,
        phone: destination,
        status: 'pending',
        adminNote: 'cash_withdrawal:$destinationType',
        createdAt: DateTime.now(),
      );
      DemoData.withdrawals = [req, ...DemoData.withdrawals];
      DemoData.ledger = [
        WalletLedgerEntry(
          id: const Uuid().v4(),
          entryType: 'withdrawal',
          direction: 'debit',
          amountXof: amountXof,
          balanceAfter: DemoData.user.walletBalanceXof,
          description: 'Retrait $destinationType',
          createdAt: DateTime.now(),
        ),
        ...DemoData.ledger,
      ];
      return req;
    }

    final row = await _client.rpc('request_cash_withdrawal', params: {
      'p_amount_xof': amountXof,
      'p_provider': provider,
      'p_destination': destination,
      'p_destination_type': destinationType,
    });
    return WithdrawalRequest.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<KycSubmission> submitKyc({
    required String fullLegalName,
    required String nationalIdNumber,
    String? city,
    DateTime? dateOfBirth,
  }) async {
    if (Env.demoMode || _client == null) {
      final sub = KycSubmission(
        id: const Uuid().v4(),
        userId: DemoData.user.id,
        fullLegalName: fullLegalName,
        nationalIdNumber: nationalIdNumber,
        status: 'pending',
        city: city,
        createdAt: DateTime.now(),
      );
      DemoData.kycSubmissions = [sub, ...DemoData.kycSubmissions];
      DemoData.user = DemoData.user.copyWith(kycStatus: 'pending');
      return sub;
    }

    final row = await _client.rpc('submit_kyc', params: {
      'p_full_legal_name': fullLegalName,
      'p_national_id_number': nationalIdNumber,
      'p_date_of_birth': dateOfBirth?.toIso8601String().split('T').first,
      'p_city': city,
    });
    return KycSubmission.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<KycSubmission>> fetchPendingKycAdmin() async {
    if (Env.demoMode || _client == null) {
      return DemoData.kycSubmissions
          .where((k) => k.status == 'pending')
          .toList();
    }

    final rows = await _client
        .from('kyc_submissions')
        .select()
        .eq('status', 'pending')
        .order('created_at');

    return (rows as List)
        .map((e) => KycSubmission.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<KycSubmission> reviewKyc({
    required String submissionId,
    required bool approve,
    String? note,
  }) async {
    if (Env.demoMode || _client == null) {
      final idx =
          DemoData.kycSubmissions.indexWhere((k) => k.id == submissionId);
      if (idx < 0) throw const AppFailure('Dossier introuvable');
      final old = DemoData.kycSubmissions[idx];
      final updated = KycSubmission(
        id: old.id,
        userId: old.userId,
        fullLegalName: old.fullLegalName,
        nationalIdNumber: old.nationalIdNumber,
        status: approve ? 'verified' : 'rejected',
        city: old.city,
        createdAt: old.createdAt,
      );
      DemoData.kycSubmissions = [...DemoData.kycSubmissions]..[idx] = updated;
      if (old.userId == DemoData.user.id) {
        DemoData.user = DemoData.user.copyWith(kycStatus: updated.status);
      }
      return updated;
    }

    final row = await _client.rpc('admin_review_kyc', params: {
      'p_submission_id': submissionId,
      'p_approve': approve,
      'p_note': note,
    });
    return KycSubmission.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<FraudEvent>> fetchFraudEvents() async {
    if (Env.demoMode || _client == null) return DemoData.fraudEvents;

    final rows = await _client
        .from('fraud_events')
        .select()
        .eq('resolved', false)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => FraudEvent.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<FinancialReport> financialReport() async {
    if (Env.demoMode || _client == null) {
      return const FinancialReport(
        grossSalesXof: 2450000,
        prizesPaidXof: 980000,
        netHoldXof: 1470000,
        holdPercent: 60,
        withdrawalsXof: 420000,
        ticketsSold: 12250,
        activePlayers: 1830,
      );
    }

    final row = await _client.rpc('admin_financial_report');
    return FinancialReport.fromJson(Map<String, dynamic>.from(row as Map));
  }
}

extension on UserProfile {
  /// Compteur simplifié démo (pas de date stockée séparément).
  int get dailySpendDateAwareSpend => totalSpentXof % 50000;
}
