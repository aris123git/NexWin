import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/failures.dart';
import '../datasources/demo_data.dart';
import '../models/models.dart';

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (Env.demoMode) return null;
  return Supabase.instance.client;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});

final ticketRepositoryProvider = Provider<TicketRepository>((ref) {
  return TicketRepository(ref.watch(supabaseClientProvider));
});

final rewardRepositoryProvider = Provider<RewardRepository>((ref) {
  return RewardRepository(ref.watch(supabaseClientProvider));
});

final campaignRepositoryProvider = Provider<CampaignRepository>((ref) {
  return CampaignRepository(ref.watch(supabaseClientProvider));
});

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(ref.watch(supabaseClientProvider));
});

final companyRepositoryProvider = Provider<CompanyRepository>((ref) {
  return CompanyRepository(ref.watch(supabaseClientProvider));
});

final socialRepositoryProvider = Provider<SocialRepository>((ref) {
  return SocialRepository(ref.watch(supabaseClientProvider));
});

// ---------------------------------------------------------------------------
// Auth + sessions
// ---------------------------------------------------------------------------
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient? _client;
  StreamSubscription<AuthState>? _sub;

  bool get isSignedIn {
    if (Env.demoMode) return DemoData.sessionActive;
    return _client?.auth.currentSession != null;
  }

  Session? get currentSession =>
      Env.demoMode ? null : _client?.auth.currentSession;

  Stream<AuthState> get authStateChanges {
    if (Env.demoMode || _client == null) {
      return const Stream<AuthState>.empty();
    }
    return _client.auth.onAuthStateChange;
  }

  Future<UserProfile?> currentProfile() async {
    if (Env.demoMode || _client == null) {
      return DemoData.sessionActive ? DemoData.user : null;
    }

    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client
        .from('users')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) return null;
    return UserProfile.fromJson(row);
  }

  Future<void> sendOtp(String phone) async {
    if (Env.demoMode || _client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return;
    }
    await _client.auth.signInWithOtp(phone: phone);
  }

  Future<UserProfile> verifyOtp({
    required String phone,
    required String token,
    String? fullName,
    String? referralCode,
  }) async {
    if (Env.demoMode || _client == null) {
      DemoData.sessionActive = true;
      if (fullName != null && fullName.isNotEmpty) {
        DemoData.user = DemoData.user.copyWith(fullName: fullName);
      }
      return DemoData.user;
    }

    final response = await _client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthFailure('OTP invalide', code: 'invalid_otp');
    }

    return ensureProfile(
      phone: phone,
      fullName: fullName,
      referralCode: referralCode,
    );
  }

  /// Création / mise à jour automatique du profil après OTP.
  Future<UserProfile> ensureProfile({
    String? phone,
    String? fullName,
    String? referralCode,
  }) async {
    if (Env.demoMode || _client == null) {
      DemoData.sessionActive = true;
      return DemoData.user;
    }

    final row = await _client.rpc('ensure_user_profile', params: {
      'p_phone': phone,
      'p_full_name': fullName,
      'p_referral_code': referralCode,
    });

    if (row is Map<String, dynamic>) {
      return UserProfile.fromJson(row);
    }
    if (row is List && row.isNotEmpty) {
      return UserProfile.fromJson(Map<String, dynamic>.from(row.first as Map));
    }

    final profile = await currentProfile();
    if (profile == null) {
      throw const AuthFailure('Profil introuvable', code: 'no_profile');
    }
    return profile;
  }

  Future<void> signOut() async {
    if (Env.demoMode || _client == null) {
      DemoData.sessionActive = false;
      return;
    }
    await _client.auth.signOut();
  }

  Future<UserProfile> updateProfile({
    String? fullName,
    String? avatarUrl,
  }) async {
    if (Env.demoMode || _client == null) {
      DemoData.user =
          DemoData.user.copyWith(fullName: fullName, avatarUrl: avatarUrl);
      return DemoData.user;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw const AuthFailure('Non authentifié');

    final row = await _client
        .from('users')
        .update({
          if (fullName != null) 'full_name': fullName,
          if (avatarUrl != null) 'avatar_url': avatarUrl,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', user.id)
        .select()
        .single();

    return UserProfile.fromJson(row);
  }

  Future<void> registerPushToken({
    required String token,
    required String platform,
  }) async {
    if (Env.demoMode || _client == null) return;
    final user = _client.auth.currentUser;
    if (user == null) return;

    await _client.from('push_tokens').upsert({
      'user_id': user.id,
      'token': token,
      'platform': platform,
      'is_active': true,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  void dispose() {
    _sub?.cancel();
  }
}

// ---------------------------------------------------------------------------
// Tickets
// ---------------------------------------------------------------------------
class TicketRepository {
  TicketRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Ticket>> fetchAvailableTickets() async {
    if (Env.demoMode || _client == null) {
      return DemoData.availableTickets
          .where((t) => t.isAvailable)
          .toList();
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('tickets')
        .select('*, campaigns(title, companies(name))')
        .eq('user_id', user.id)
        .inFilter('status', ['assigned', 'available'])
        .order('assigned_at', ascending: false);

    return (rows as List).map(_mapTicket).toList();
  }

  Future<Ticket?> fetchTicketById(String id) async {
    if (Env.demoMode || _client == null) {
      try {
        return DemoData.availableTickets.firstWhere((t) => t.id == id);
      } catch (_) {
        return DemoData.availableTickets.isNotEmpty
            ? DemoData.availableTickets.first
            : null;
      }
    }

    final row = await _client
        .from('tickets')
        .select('*, campaigns(title, companies(name))')
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return _mapTicket(row);
  }

  Future<List<ScratchHistoryItem>> fetchHistory() async {
    if (Env.demoMode || _client == null) return DemoData.history;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('scratch_history')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(50);

    return (rows as List)
        .map((e) =>
            ScratchHistoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Ticket> claimCampaignTicket(String campaignId) async {
    if (Env.demoMode || _client == null) {
      final campaign = DemoData.campaigns.firstWhere(
        (c) => c.id == campaignId,
        orElse: () => DemoData.campaigns.first,
      );
      final ticket = Ticket(
        id: const Uuid().v4(),
        campaignId: campaign.id,
        userId: DemoData.user.id,
        code: 'SW-DM-${DateTime.now().millisecondsSinceEpoch % 10000}',
        status: TicketStatus.assigned,
        campaignTitle: campaign.title,
        companyName: campaign.companyName,
        assignedAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 7)),
      );
      DemoData.availableTickets = [...DemoData.availableTickets, ticket];
      DemoData.user = DemoData.user.copyWith(
        ticketsAvailable: DemoData.user.ticketsAvailable + 1,
      );
      return ticket;
    }

    final row = await _client.rpc(
      'claim_campaign_ticket',
      params: {'p_campaign_id': campaignId},
    );
    return Ticket.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<Map<String, dynamic>> redeemQrCode(String code) async {
    if (Env.demoMode || _client == null) {
      if (code.trim().toUpperCase() != 'MARINA-OUAGA-01') {
        throw const ScratchFailure('QR invalide', code: 'QR_INVALID');
      }
      final ticket = await claimCampaignTicket(DemoData.campaigns.first.id);
      return {
        'tickets_granted': 1,
        'campaign_id': ticket.campaignId,
        'label': 'Marina Market · Caisse 1',
      };
    }

    final row = await _client.rpc(
      'redeem_store_qr',
      params: {'p_code': code},
    );
    return Map<String, dynamic>.from(row as Map);
  }

  Future<ScratchResult> scratchTicket(String ticketId) async {
    if (Env.demoMode || _client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      final result = DemoData.demoScratch(ticketId);
      DemoData.availableTickets = DemoData.availableTickets
          .where((t) => t.id != ticketId)
          .toList();
      DemoData.user = DemoData.user.copyWith(
        ticketsAvailable: (DemoData.user.ticketsAvailable - 1).clamp(0, 9999),
        pointsBalance:
            DemoData.user.pointsBalance + result.pointsAwarded,
      );
      DemoData.history = [
        ScratchHistoryItem(
          id: const Uuid().v4(),
          ticketId: ticketId,
          userId: DemoData.user.id,
          isWinner: result.isWinner,
          campaignTitle: 'Campagne ScratchWin',
          rewardName: result.reward?.name,
          createdAt: DateTime.now(),
        ),
        ...DemoData.history,
      ];
      if (result.isWinner && result.reward != null) {
        DemoData.userRewards = [
          UserReward(
            id: const Uuid().v4(),
            userId: DemoData.user.id,
            rewardId: result.reward!.id,
            status: result.reward!.type == RewardType.points
                ? 'credited'
                : 'pending',
            rewardName: result.reward!.name,
            rewardType: result.reward!.type,
            valuePoints: result.reward!.valuePoints,
            valueAmount: result.reward!.valueAmount,
            ticketId: ticketId,
            createdAt: DateTime.now(),
          ),
          ...DemoData.userRewards,
        ];
      }
      return result;
    }

    final response = await _client.functions.invoke(
      'scratch-ticket',
      body: {
        'ticket_id': ticketId,
        'platform': 'flutter',
        'app_version': '1.0.0',
        'scratched_at_client': DateTime.now().toIso8601String(),
      },
    );

    if (response.status != 200) {
      final error = response.data is Map
          ? (response.data as Map)['error']?.toString()
          : null;
      throw ScratchFailure(
        error ?? 'Impossible de gratter ce ticket',
        code: 'scratch_failed',
      );
    }

    return ScratchResult.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Ticket _mapTicket(dynamic e) {
    final map = Map<String, dynamic>.from(e as Map);
    final campaigns = map['campaigns'];
    if (campaigns is Map) {
      map['campaign_title'] = campaigns['title'];
      final companies = campaigns['companies'];
      if (companies is Map) map['company_name'] = companies['name'];
    }
    return Ticket.fromJson(map);
  }
}

// ---------------------------------------------------------------------------
// Rewards / catalogue / retraits
// ---------------------------------------------------------------------------
class RewardRepository {
  RewardRepository(this._client);

  final SupabaseClient? _client;

  Future<List<UserReward>> fetchUserRewards() async {
    if (Env.demoMode || _client == null) return DemoData.userRewards;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('user_rewards')
        .select('*, rewards(name, type, value_points, value_amount)')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (rows as List).map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      final rewards = map['rewards'];
      if (rewards is Map) {
        map['reward_name'] = rewards['name'];
        map['reward_type'] = rewards['type'];
        map['value_points'] = rewards['value_points'];
        map['value_amount'] = rewards['value_amount'];
      }
      return UserReward.fromJson(map);
    }).toList();
  }

  Future<List<CatalogItem>> fetchCatalog() async {
    if (Env.demoMode || _client == null) return DemoData.catalog;

    final rows = await _client
        .from('reward_catalog')
        .select()
        .eq('is_active', true)
        .order('points_cost');

    return (rows as List)
        .map((e) => CatalogItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Map<String, dynamic>> convertCatalogItem(String catalogId) async {
    if (Env.demoMode || _client == null) {
      final item = DemoData.catalog.firstWhere((c) => c.id == catalogId);
      if (DemoData.user.pointsBalance < item.pointsCost) {
        throw const AppFailure('Points insuffisants', code: 'INSUFFICIENT_POINTS');
      }
      DemoData.user = DemoData.user.copyWith(
        pointsBalance: DemoData.user.pointsBalance - item.pointsCost,
      );
      final req = WithdrawalRequest(
        id: const Uuid().v4(),
        userId: DemoData.user.id,
        amountPoints: item.pointsCost,
        amountXof: item.valueAmount?.toInt() ?? 0,
        provider: 'points',
        phone: DemoData.user.phone,
        status: 'pending',
        adminNote: 'Conversion catalogue: ${item.name}',
        createdAt: DateTime.now(),
      );
      DemoData.withdrawals = [req, ...DemoData.withdrawals];
      DemoData.transactions = [
        WalletTransaction(
          id: const Uuid().v4(),
          userId: DemoData.user.id,
          type: 'catalog_convert',
          amount: item.pointsCost,
          direction: 'debit',
          description: 'Conversion · ${item.name}',
          createdAt: DateTime.now(),
        ),
        ...DemoData.transactions,
      ];
      return {
        'ok': true,
        'name': item.name,
        'points_spent': item.pointsCost,
        'request_id': req.id,
      };
    }

    final row = await _client.rpc(
      'convert_catalog_item',
      params: {'p_catalog_id': catalogId},
    );
    return Map<String, dynamic>.from(row as Map);
  }

  Future<WithdrawalRequest> requestWithdrawal({
    required int amountPoints,
    required String provider,
    required String phone,
  }) async {
    if (Env.demoMode || _client == null) {
      if (amountPoints < AppConstants.minWithdrawalPoints) {
        throw const AppFailure('Minimum 100 points');
      }
      if (DemoData.user.pointsBalance < amountPoints) {
        throw const AppFailure('Points insuffisants');
      }
      DemoData.user = DemoData.user.copyWith(
        pointsBalance: DemoData.user.pointsBalance - amountPoints,
      );
      final req = WithdrawalRequest(
        id: const Uuid().v4(),
        userId: DemoData.user.id,
        amountPoints: amountPoints,
        amountXof: amountPoints * AppConstants.pointsToXofRate,
        provider: provider,
        phone: phone,
        status: 'pending',
        createdAt: DateTime.now(),
      );
      DemoData.withdrawals = [req, ...DemoData.withdrawals];
      return req;
    }

    final row = await _client.rpc('request_withdrawal', params: {
      'p_amount_points': amountPoints,
      'p_provider': provider,
      'p_phone': phone,
    });
    return WithdrawalRequest.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<WithdrawalRequest>> fetchWithdrawals() async {
    if (Env.demoMode || _client == null) return DemoData.withdrawals;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('withdrawal_requests')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) =>
            WithdrawalRequest.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<WithdrawalRequest>> fetchPendingWithdrawalsAdmin() async {
    if (Env.demoMode || _client == null) {
      return DemoData.withdrawals.where((w) => w.status == 'pending').toList();
    }

    final rows = await _client
        .from('withdrawal_requests')
        .select()
        .eq('status', 'pending')
        .order('created_at');

    return (rows as List)
        .map((e) =>
            WithdrawalRequest.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<WithdrawalRequest> reviewWithdrawal({
    required String requestId,
    required bool approve,
    String? note,
  }) async {
    if (Env.demoMode || _client == null) {
      final idx = DemoData.withdrawals.indexWhere((w) => w.id == requestId);
      if (idx < 0) throw const AppFailure('Demande introuvable');
      final old = DemoData.withdrawals[idx];
      final updated = WithdrawalRequest(
        id: old.id,
        userId: old.userId,
        amountPoints: old.amountPoints,
        amountXof: old.amountXof,
        provider: old.provider,
        phone: old.phone,
        status: approve ? 'approved' : 'rejected',
        adminNote: note,
        createdAt: old.createdAt,
      );
      DemoData.withdrawals = [...DemoData.withdrawals]..[idx] = updated;
      if (!approve) {
        DemoData.user = DemoData.user.copyWith(
          pointsBalance: DemoData.user.pointsBalance + old.amountPoints,
        );
      }
      return updated;
    }

    final row = await _client.rpc('admin_review_withdrawal', params: {
      'p_request_id': requestId,
      'p_approve': approve,
      'p_note': note,
    });
    return WithdrawalRequest.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<Partner>> fetchPartners() async {
    if (Env.demoMode || _client == null) return DemoData.partners;

    final rows = await _client
        .from('companies')
        .select()
        .eq('is_partner', true)
        .order('name');

    return (rows as List)
        .map((e) => Partner.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<WalletTransaction>> fetchTransactions() async {
    if (Env.demoMode || _client == null) return DemoData.transactions;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('transactions')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(50);

    return (rows as List)
        .map((e) =>
            WalletTransaction.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

// ---------------------------------------------------------------------------
// Campaigns
// ---------------------------------------------------------------------------
class CampaignRepository {
  CampaignRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Campaign>> fetchActiveCampaigns() async {
    if (Env.demoMode || _client == null) return DemoData.campaigns;

    final rows = await _client
        .from('campaigns')
        .select('*, companies(name)')
        .eq('status', 'active')
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => Campaign.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

// ---------------------------------------------------------------------------
// Payments
// ---------------------------------------------------------------------------
class PaymentRepository {
  PaymentRepository(this._client);

  final SupabaseClient? _client;

  Future<PaymentIntent> createIntent({
    required String provider,
    required String purpose,
    required int amountXof,
    String? phone,
  }) async {
    if (Env.demoMode || _client == null) {
      final intent = PaymentIntent(
        id: const Uuid().v4(),
        provider: provider,
        purpose: purpose,
        amountXof: amountXof,
        status: 'pending',
        phone: phone,
        externalRef: 'SWPAY-DEMO-${DateTime.now().millisecondsSinceEpoch}',
        createdAt: DateTime.now(),
      );
      DemoData.payments = [intent, ...DemoData.payments];
      return intent;
    }

    final row = await _client.rpc('create_payment_intent', params: {
      'p_provider': provider,
      'p_purpose': purpose,
      'p_amount_xof': amountXof,
      'p_phone': phone,
      'p_metadata': <String, dynamic>{},
    });
    return PaymentIntent.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<PaymentIntent>> fetchPayments() async {
    if (Env.demoMode || _client == null) return DemoData.payments;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('payment_intents')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => PaymentIntent.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

// ---------------------------------------------------------------------------
// Company admin
// ---------------------------------------------------------------------------
class CompanyRepository {
  CompanyRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Company>> fetchMyCompanies() async {
    if (Env.demoMode || _client == null) {
      return [
        const Company(
          id: 'co-orange',
          name: 'Orange Burkina',
          isVerified: true,
        ),
      ];
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('companies')
        .select()
        .eq('owner_user_id', user.id);

    return (rows as List)
        .map((e) => Company.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Campaign> createCampaign({
    required String companyId,
    required String title,
    String? description,
    required int totalTickets,
    double noWinWeight = 30,
  }) async {
    if (Env.demoMode || _client == null) {
      final campaign = Campaign(
        id: const Uuid().v4(),
        companyId: companyId,
        title: title,
        description: description,
        companyName: 'Orange Burkina',
        totalTickets: totalTickets,
        remainingTickets: totalTickets,
        status: CampaignStatus.draft,
        startsAt: DateTime.now(),
      );
      DemoData.companyCampaigns = [campaign, ...DemoData.companyCampaigns];
      return campaign;
    }

    final row = await _client.rpc('company_create_campaign', params: {
      'p_company_id': companyId,
      'p_title': title,
      'p_description': description,
      'p_total_tickets': totalTickets,
      'p_no_win_weight': noWinWeight,
    });
    return Campaign.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<Reward> addReward({
    required String campaignId,
    required String name,
    required RewardType type,
    required int quantity,
    required double weight,
    double? valueAmount,
    int? valuePoints,
    String? partnerName,
  }) async {
    if (Env.demoMode || _client == null) {
      return Reward(
        id: const Uuid().v4(),
        campaignId: campaignId,
        name: name,
        type: type,
        quantityTotal: quantity,
        quantityRemaining: quantity,
        probabilityWeight: weight,
        valueAmount: valueAmount,
        valuePoints: valuePoints,
        partnerName: partnerName,
      );
    }

    final row = await _client.rpc('company_add_reward', params: {
      'p_campaign_id': campaignId,
      'p_name': name,
      'p_type': type.name,
      'p_quantity': quantity,
      'p_weight': weight,
      'p_value_amount': valueAmount,
      'p_value_points': valuePoints,
      'p_partner_name': partnerName,
    });
    return Reward.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<CampaignStats> campaignStats(String campaignId) async {
    if (Env.demoMode || _client == null) {
      return CampaignStats(
        campaignId: campaignId,
        ticketsTotal: 120,
        ticketsScratched: 84,
        ticketsWon: 31,
        winRate: 36.9,
        remainingTickets: 36,
      );
    }

    final row = await _client.rpc(
      'company_campaign_stats',
      params: {'p_campaign_id': campaignId},
    );
    return CampaignStats.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<List<Campaign>> fetchCompanyCampaigns(String companyId) async {
    if (Env.demoMode || _client == null) return DemoData.companyCampaigns;

    final rows = await _client
        .from('campaigns')
        .select('*, companies(name)')
        .eq('company_id', companyId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => Campaign.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

// ---------------------------------------------------------------------------
// Social: leaderboard / referral helpers
// ---------------------------------------------------------------------------
class SocialRepository {
  SocialRepository(this._client);

  final SupabaseClient? _client;

  Future<List<LeaderboardEntry>> fetchLeaderboard() async {
    if (Env.demoMode || _client == null) return DemoData.leaderboard;

    final rows = await _client.from('leaderboard').select().limit(50);
    return (rows as List)
        .map((e) =>
            LeaderboardEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
