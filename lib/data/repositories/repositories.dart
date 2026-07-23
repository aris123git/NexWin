import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env.dart';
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

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient? _client;

  Future<UserProfile?> currentProfile() async {
    if (Env.demoMode || _client == null) return DemoData.user;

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
    if (Env.demoMode || _client == null) return;
    await _client.auth.signInWithOtp(phone: phone);
  }

  Future<UserProfile> verifyOtp({
    required String phone,
    required String token,
  }) async {
    if (Env.demoMode || _client == null) return DemoData.user;

    final response = await _client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthFailure('OTP invalide', code: 'invalid_otp');
    }

    final profile = await currentProfile();
    return profile ??
        UserProfile(id: user.id, phone: phone, pointsBalance: 0);
  }

  Future<void> signOut() async {
    if (Env.demoMode || _client == null) return;
    await _client.auth.signOut();
  }

  Future<UserProfile> updateProfile({
    String? fullName,
    String? avatarUrl,
  }) async {
    if (Env.demoMode || _client == null) {
      return DemoData.user.copyWith(fullName: fullName, avatarUrl: avatarUrl);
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
}

class TicketRepository {
  TicketRepository(this._client);

  final SupabaseClient? _client;

  Future<List<Ticket>> fetchAvailableTickets() async {
    if (Env.demoMode || _client == null) return DemoData.availableTickets;

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final rows = await _client
        .from('tickets')
        .select(
          '*, campaigns(title, companies(name))',
        )
        .eq('user_id', user.id)
        .inFilter('status', ['assigned', 'available'])
        .order('assigned_at', ascending: false);

    return (rows as List)
        .map((e) {
          final map = Map<String, dynamic>.from(e as Map);
          final campaigns = map['campaigns'];
          if (campaigns is Map) {
            map['campaign_title'] = campaigns['title'];
            final companies = campaigns['companies'];
            if (companies is Map) {
              map['company_name'] = companies['name'];
            }
          }
          return Ticket.fromJson(map);
        })
        .toList();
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
        .map((e) => ScratchHistoryItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Tirage sécurisé côté serveur via RPC / Edge Function.
  /// Le client ne décide jamais du gain.
  Future<ScratchResult> scratchTicket(String ticketId) async {
    if (Env.demoMode || _client == null) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      return DemoData.demoScratch(ticketId);
    }

    final response = await _client.functions.invoke(
      'scratch-ticket',
      body: {'ticket_id': ticketId},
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

    final data = Map<String, dynamic>.from(response.data as Map);
    return ScratchResult.fromJson(data);
  }
}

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
}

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
