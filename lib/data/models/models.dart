import 'package:equatable/equatable.dart';

import '../../core/constants/app_constants.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.id,
    required this.phone,
    this.fullName,
    this.avatarUrl,
    this.pointsBalance = 0,
    this.walletBalanceXof = 0,
    this.ticketsAvailable = 0,
    this.referralCode,
    this.role = 'user',
    this.kycStatus = 'none',
    this.accountStatus = 'active',
    this.phoneVerified = false,
    this.totalSpentXof = 0,
    this.totalWonXof = 0,
    this.createdAt,
  });

  final String id;
  final String phone;
  final String? fullName;
  final String? avatarUrl;
  final int pointsBalance;
  final int walletBalanceXof;
  final int ticketsAvailable;
  final String? referralCode;
  final String role;
  final String kycStatus;
  final String accountStatus;
  final bool phoneVerified;
  final int totalSpentXof;
  final int totalWonXof;
  final DateTime? createdAt;

  bool get isAdmin => role == 'admin';
  bool get isCompanyAdmin => role == 'company_admin' || role == 'admin';
  bool get isKycVerified => kycStatus == 'verified';
  bool get isAccountActive => accountStatus == 'active';

  String get displayName =>
      (fullName != null && fullName!.trim().isNotEmpty) ? fullName! : phone;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      phone: json['phone'] as String? ?? '',
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      pointsBalance: (json['points_balance'] as num?)?.toInt() ?? 0,
      walletBalanceXof: (json['wallet_balance_xof'] as num?)?.toInt() ?? 0,
      ticketsAvailable: (json['tickets_available'] as num?)?.toInt() ?? 0,
      referralCode: json['referral_code'] as String?,
      role: json['role'] as String? ?? 'user',
      kycStatus: json['kyc_status'] as String? ?? 'none',
      accountStatus: json['account_status'] as String? ?? 'active',
      phoneVerified: json['phone_verified'] as bool? ?? false,
      totalSpentXof: (json['total_spent_xof'] as num?)?.toInt() ?? 0,
      totalWonXof: (json['total_won_xof'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'full_name': fullName,
        'avatar_url': avatarUrl,
        'points_balance': pointsBalance,
        'wallet_balance_xof': walletBalanceXof,
        'tickets_available': ticketsAvailable,
        'referral_code': referralCode,
        'role': role,
        'kyc_status': kycStatus,
        'account_status': accountStatus,
        'phone_verified': phoneVerified,
        'total_spent_xof': totalSpentXof,
        'total_won_xof': totalWonXof,
        'created_at': createdAt?.toIso8601String(),
      };

  UserProfile copyWith({
    String? fullName,
    String? avatarUrl,
    int? pointsBalance,
    int? walletBalanceXof,
    int? ticketsAvailable,
    String? role,
    String? kycStatus,
    String? accountStatus,
    bool? phoneVerified,
    int? totalSpentXof,
    int? totalWonXof,
  }) {
    return UserProfile(
      id: id,
      phone: phone,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      walletBalanceXof: walletBalanceXof ?? this.walletBalanceXof,
      ticketsAvailable: ticketsAvailable ?? this.ticketsAvailable,
      referralCode: referralCode,
      role: role ?? this.role,
      kycStatus: kycStatus ?? this.kycStatus,
      accountStatus: accountStatus ?? this.accountStatus,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      totalSpentXof: totalSpentXof ?? this.totalSpentXof,
      totalWonXof: totalWonXof ?? this.totalWonXof,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phone,
        fullName,
        pointsBalance,
        walletBalanceXof,
        ticketsAvailable,
        role,
        kycStatus,
      ];
}

class Company extends Equatable {
  const Company({
    required this.id,
    required this.name,
    this.logoUrl,
    this.countryCode = 'BF',
    this.isVerified = false,
  });

  final String id;
  final String name;
  final String? logoUrl;
  final String countryCode;
  final bool isVerified;

  factory Company.fromJson(Map<String, dynamic> json) {
    return Company(
      id: json['id'] as String,
      name: json['name'] as String,
      logoUrl: json['logo_url'] as String?,
      countryCode: json['country_code'] as String? ?? 'BF',
      isVerified: json['is_verified'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [id, name];
}

class Campaign extends Equatable {
  const Campaign({
    required this.id,
    required this.companyId,
    required this.title,
    required this.totalTickets,
    required this.remainingTickets,
    required this.status,
    this.description,
    this.coverUrl,
    this.companyName,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String companyId;
  final String title;
  final String? description;
  final String? coverUrl;
  final String? companyName;
  final int totalTickets;
  final int remainingTickets;
  final CampaignStatus status;
  final DateTime? startsAt;
  final DateTime? endsAt;

  factory Campaign.fromJson(Map<String, dynamic> json) {
    return Campaign(
      id: json['id'] as String,
      companyId: json['company_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      coverUrl: json['cover_url'] as String?,
      companyName: json['company_name'] as String? ??
          (json['companies'] is Map
              ? (json['companies'] as Map)['name'] as String?
              : null),
      totalTickets: (json['total_tickets'] as num?)?.toInt() ?? 0,
      remainingTickets: (json['remaining_tickets'] as num?)?.toInt() ?? 0,
      status: CampaignStatus.fromString(json['status'] as String? ?? 'draft'),
      startsAt: json['starts_at'] != null
          ? DateTime.tryParse(json['starts_at'] as String)
          : null,
      endsAt: json['ends_at'] != null
          ? DateTime.tryParse(json['ends_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, title, status, remainingTickets];
}

class Reward extends Equatable {
  const Reward({
    required this.id,
    required this.campaignId,
    required this.name,
    required this.type,
    required this.quantityTotal,
    required this.quantityRemaining,
    required this.probabilityWeight,
    this.description,
    this.valueAmount,
    this.valuePoints,
    this.imageUrl,
    this.partnerName,
  });

  final String id;
  final String campaignId;
  final String name;
  final String? description;
  final RewardType type;
  final int quantityTotal;
  final int quantityRemaining;
  final double probabilityWeight;
  final double? valueAmount;
  final int? valuePoints;
  final String? imageUrl;
  final String? partnerName;

  factory Reward.fromJson(Map<String, dynamic> json) {
    return Reward(
      id: json['id'] as String,
      campaignId: json['campaign_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      type: RewardType.fromString(json['type'] as String? ?? 'points'),
      quantityTotal: (json['quantity_total'] as num?)?.toInt() ?? 0,
      quantityRemaining: (json['quantity_remaining'] as num?)?.toInt() ?? 0,
      probabilityWeight:
          (json['probability_weight'] as num?)?.toDouble() ?? 0,
      valueAmount: (json['value_amount'] as num?)?.toDouble(),
      valuePoints: (json['value_points'] as num?)?.toInt(),
      imageUrl: json['image_url'] as String?,
      partnerName: json['partner_name'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name, type, quantityRemaining];
}

class Ticket extends Equatable {
  const Ticket({
    required this.id,
    required this.campaignId,
    required this.status,
    this.userId,
    this.code,
    this.campaignTitle,
    this.companyName,
    this.rewardId,
    this.rewardName,
    this.rewardType,
    this.isWinner,
    this.assignedAt,
    this.scratchedAt,
    this.expiresAt,
  });

  final String id;
  final String campaignId;
  final String? userId;
  final String? code;
  final TicketStatus status;
  final String? campaignTitle;
  final String? companyName;
  final String? rewardId;
  final String? rewardName;
  final RewardType? rewardType;
  final bool? isWinner;
  final DateTime? assignedAt;
  final DateTime? scratchedAt;
  final DateTime? expiresAt;

  bool get isAvailable =>
      status == TicketStatus.available || status == TicketStatus.assigned;

  bool get isScratched => status == TicketStatus.scratched;

  factory Ticket.fromJson(Map<String, dynamic> json) {
    RewardType? rewardType;
    final typeRaw = json['reward_type'] as String?;
    if (typeRaw != null) {
      rewardType = RewardType.fromString(typeRaw);
    }

    return Ticket(
      id: json['id'] as String,
      campaignId: json['campaign_id'] as String,
      userId: json['user_id'] as String?,
      code: json['code'] as String?,
      status: TicketStatus.fromString(json['status'] as String? ?? 'available'),
      campaignTitle: json['campaign_title'] as String? ??
          (json['campaigns'] is Map
              ? (json['campaigns'] as Map)['title'] as String?
              : null),
      companyName: json['company_name'] as String?,
      rewardId: json['reward_id'] as String?,
      rewardName: json['reward_name'] as String?,
      rewardType: rewardType,
      isWinner: json['is_winner'] as bool?,
      assignedAt: json['assigned_at'] != null
          ? DateTime.tryParse(json['assigned_at'] as String)
          : null,
      scratchedAt: json['scratched_at'] != null
          ? DateTime.tryParse(json['scratched_at'] as String)
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'] as String)
          : null,
    );
  }

  Ticket copyWith({
    TicketStatus? status,
    String? rewardId,
    String? rewardName,
    RewardType? rewardType,
    bool? isWinner,
    DateTime? scratchedAt,
  }) {
    return Ticket(
      id: id,
      campaignId: campaignId,
      userId: userId,
      code: code,
      status: status ?? this.status,
      campaignTitle: campaignTitle,
      companyName: companyName,
      rewardId: rewardId ?? this.rewardId,
      rewardName: rewardName ?? this.rewardName,
      rewardType: rewardType ?? this.rewardType,
      isWinner: isWinner ?? this.isWinner,
      assignedAt: assignedAt,
      scratchedAt: scratchedAt ?? this.scratchedAt,
      expiresAt: expiresAt,
    );
  }

  @override
  List<Object?> get props => [id, status, rewardId, isWinner];
}

class UserReward extends Equatable {
  const UserReward({
    required this.id,
    required this.userId,
    required this.rewardId,
    required this.status,
    this.rewardName,
    this.rewardType,
    this.valuePoints,
    this.valueAmount,
    this.ticketId,
    this.claimedAt,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String rewardId;
  final String status;
  final String? rewardName;
  final RewardType? rewardType;
  final int? valuePoints;
  final double? valueAmount;
  final String? ticketId;
  final DateTime? claimedAt;
  final DateTime? createdAt;

  factory UserReward.fromJson(Map<String, dynamic> json) {
    return UserReward(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      rewardId: json['reward_id'] as String,
      status: json['status'] as String? ?? 'pending',
      rewardName: json['reward_name'] as String? ??
          (json['rewards'] is Map
              ? (json['rewards'] as Map)['name'] as String?
              : null),
      rewardType: json['reward_type'] != null
          ? RewardType.fromString(json['reward_type'] as String)
          : null,
      valuePoints: (json['value_points'] as num?)?.toInt(),
      valueAmount: (json['value_amount'] as num?)?.toDouble(),
      ticketId: json['ticket_id'] as String?,
      claimedAt: json['claimed_at'] != null
          ? DateTime.tryParse(json['claimed_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, rewardId, status];
}

class ScratchResult extends Equatable {
  const ScratchResult({
    required this.ticketId,
    required this.isWinner,
    this.reward,
    this.pointsAwarded = 0,
    this.cashAwarded = 0,
    this.walletBalanceXof,
    this.message,
  });

  final String ticketId;
  final bool isWinner;
  final Reward? reward;
  final int pointsAwarded;
  final int cashAwarded;
  final int? walletBalanceXof;
  final String? message;

  factory ScratchResult.fromJson(Map<String, dynamic> json) {
    return ScratchResult(
      ticketId: json['ticket_id'] as String,
      isWinner: json['is_winner'] as bool? ?? false,
      reward: json['reward'] is Map<String, dynamic>
          ? Reward.fromJson(json['reward'] as Map<String, dynamic>)
          : null,
      pointsAwarded: (json['points_awarded'] as num?)?.toInt() ?? 0,
      cashAwarded: (json['cash_awarded'] as num?)?.toInt() ?? 0,
      walletBalanceXof: (json['wallet_balance_xof'] as num?)?.toInt(),
      message: json['message'] as String?,
    );
  }

  @override
  List<Object?> get props =>
      [ticketId, isWinner, reward, pointsAwarded, cashAwarded];
}

class ScratchHistoryItem extends Equatable {
  const ScratchHistoryItem({
    required this.id,
    required this.ticketId,
    required this.userId,
    required this.isWinner,
    this.campaignTitle,
    this.rewardName,
    this.createdAt,
  });

  final String id;
  final String ticketId;
  final String userId;
  final bool isWinner;
  final String? campaignTitle;
  final String? rewardName;
  final DateTime? createdAt;

  factory ScratchHistoryItem.fromJson(Map<String, dynamic> json) {
    return ScratchHistoryItem(
      id: json['id'] as String,
      ticketId: json['ticket_id'] as String,
      userId: json['user_id'] as String,
      isWinner: json['is_winner'] as bool? ?? false,
      campaignTitle: json['campaign_title'] as String?,
      rewardName: json['reward_name'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, ticketId, isWinner];
}

class Partner extends Equatable {
  const Partner({
    required this.id,
    required this.name,
    this.category,
    this.logoUrl,
    this.description,
    this.city,
  });

  final String id;
  final String name;
  final String? category;
  final String? logoUrl;
  final String? description;
  final String? city;

  factory Partner.fromJson(Map<String, dynamic> json) {
    return Partner(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String?,
      logoUrl: json['logo_url'] as String?,
      description: json['description'] as String?,
      city: json['city'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name];
}

class WalletTransaction extends Equatable {
  const WalletTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.direction,
    this.description,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String type;
  final int amount;
  final String direction; // credit | debit
  final String? description;
  final DateTime? createdAt;

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: json['type'] as String,
      amount: (json['amount'] as num).toInt(),
      direction: json['direction'] as String,
      description: json['description'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, type, amount, direction];
}

class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.type,
    required this.pointsCost,
    this.description,
    this.valueAmount,
    this.partnerName,
    this.stock = 0,
  });

  final String id;
  final String name;
  final RewardType type;
  final int pointsCost;
  final String? description;
  final double? valueAmount;
  final String? partnerName;
  final int stock;

  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    return CatalogItem(
      id: json['id'] as String,
      name: json['name'] as String,
      type: RewardType.fromString(json['type'] as String? ?? 'voucher'),
      pointsCost: (json['points_cost'] as num).toInt(),
      description: json['description'] as String?,
      valueAmount: (json['value_amount'] as num?)?.toDouble(),
      partnerName: json['partner_name'] as String?,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, pointsCost, stock];
}

class WithdrawalRequest extends Equatable {
  const WithdrawalRequest({
    required this.id,
    required this.userId,
    required this.amountPoints,
    required this.amountXof,
    required this.provider,
    required this.phone,
    required this.status,
    this.adminNote,
    this.createdAt,
  });

  final String id;
  final String userId;
  final int amountPoints;
  final int amountXof;
  final String provider;
  final String phone;
  final String status;
  final String? adminNote;
  final DateTime? createdAt;

  factory WithdrawalRequest.fromJson(Map<String, dynamic> json) {
    return WithdrawalRequest(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      amountPoints: (json['amount_points'] as num).toInt(),
      amountXof: (json['amount_xof'] as num).toInt(),
      provider: json['provider'] as String,
      phone: json['phone'] as String,
      status: json['status'] as String? ?? 'pending',
      adminNote: json['admin_note'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, status, amountPoints];
}

class PaymentIntent extends Equatable {
  const PaymentIntent({
    required this.id,
    required this.provider,
    required this.purpose,
    required this.amountXof,
    required this.status,
    this.phone,
    this.externalRef,
    this.createdAt,
  });

  final String id;
  final String provider;
  final String purpose;
  final int amountXof;
  final String status;
  final String? phone;
  final String? externalRef;
  final DateTime? createdAt;

  factory PaymentIntent.fromJson(Map<String, dynamic> json) {
    return PaymentIntent(
      id: json['id'] as String,
      provider: json['provider'] as String,
      purpose: json['purpose'] as String,
      amountXof: (json['amount_xof'] as num).toInt(),
      status: json['status'] as String? ?? 'created',
      phone: json['phone'] as String?,
      externalRef: json['external_ref'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, status, provider];
}

class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.id,
    required this.displayName,
    required this.pointsBalance,
    required this.rank,
  });

  final String id;
  final String displayName;
  final int pointsBalance;
  final int rank;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      id: json['id'] as String,
      displayName: json['display_name'] as String? ?? 'Joueur',
      pointsBalance: (json['points_balance'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [id, rank, pointsBalance];
}

class CampaignStats extends Equatable {
  const CampaignStats({
    required this.campaignId,
    required this.ticketsTotal,
    required this.ticketsScratched,
    required this.ticketsWon,
    required this.winRate,
    required this.remainingTickets,
  });

  final String campaignId;
  final int ticketsTotal;
  final int ticketsScratched;
  final int ticketsWon;
  final double winRate;
  final int remainingTickets;

  factory CampaignStats.fromJson(Map<String, dynamic> json) {
    return CampaignStats(
      campaignId: json['campaign_id'] as String,
      ticketsTotal: (json['tickets_total'] as num?)?.toInt() ?? 0,
      ticketsScratched: (json['tickets_scratched'] as num?)?.toInt() ?? 0,
      ticketsWon: (json['tickets_won'] as num?)?.toInt() ?? 0,
      winRate: (json['win_rate'] as num?)?.toDouble() ?? 0,
      remainingTickets: (json['remaining_tickets'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [campaignId, ticketsScratched, winRate];
}

class LotteryGame extends Equatable {
  const LotteryGame({
    required this.id,
    required this.slug,
    required this.title,
    required this.ticketPriceXof,
    this.campaignId,
    this.description,
    this.maxTicketsPerUserDay = 50,
    this.isActive = true,
  });

  final String id;
  final String slug;
  final String title;
  final int ticketPriceXof;
  final String? campaignId;
  final String? description;
  final int maxTicketsPerUserDay;
  final bool isActive;

  factory LotteryGame.fromJson(Map<String, dynamic> json) {
    return LotteryGame(
      id: json['id'] as String,
      slug: json['slug'] as String,
      title: json['title'] as String,
      ticketPriceXof: (json['ticket_price_xof'] as num).toInt(),
      campaignId: json['campaign_id'] as String?,
      description: json['description'] as String?,
      maxTicketsPerUserDay:
          (json['max_tickets_per_user_day'] as num?)?.toInt() ?? 50,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [id, slug, ticketPriceXof];
}

class TicketPurchase extends Equatable {
  const TicketPurchase({
    required this.id,
    required this.userId,
    required this.gameId,
    required this.quantity,
    required this.unitPriceXof,
    required this.totalXof,
    required this.provider,
    required this.status,
    this.ticketIds = const [],
    this.createdAt,
    this.gameTitle,
  });

  final String id;
  final String userId;
  final String gameId;
  final int quantity;
  final int unitPriceXof;
  final int totalXof;
  final String provider;
  final String status;
  final List<String> ticketIds;
  final DateTime? createdAt;
  final String? gameTitle;

  factory TicketPurchase.fromJson(Map<String, dynamic> json) {
    final rawIds = json['ticket_ids'];
    return TicketPurchase(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      gameId: json['game_id'] as String,
      quantity: (json['quantity'] as num).toInt(),
      unitPriceXof: (json['unit_price_xof'] as num).toInt(),
      totalXof: (json['total_xof'] as num).toInt(),
      provider: json['provider'] as String,
      status: json['status'] as String? ?? 'completed',
      ticketIds: rawIds is List
          ? rawIds.map((e) => e.toString()).toList()
          : const [],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      gameTitle: json['game_title'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, quantity, totalXof, status];
}

class PurchaseResult extends Equatable {
  const PurchaseResult({
    required this.purchaseId,
    required this.quantity,
    required this.totalXof,
    required this.ticketIds,
    this.externalRef,
    this.message,
  });

  final String purchaseId;
  final int quantity;
  final int totalXof;
  final List<String> ticketIds;
  final String? externalRef;
  final String? message;

  factory PurchaseResult.fromJson(Map<String, dynamic> json) {
    final rawIds = json['ticket_ids'];
    return PurchaseResult(
      purchaseId: json['purchase_id'] as String,
      quantity: (json['quantity'] as num).toInt(),
      totalXof: (json['total_xof'] as num).toInt(),
      ticketIds: rawIds is List
          ? rawIds.map((e) => e.toString()).toList()
          : const [],
      externalRef: json['external_ref'] as String?,
      message: json['message'] as String?,
    );
  }

  @override
  List<Object?> get props => [purchaseId, quantity, totalXof];
}

class WalletLedgerEntry extends Equatable {
  const WalletLedgerEntry({
    required this.id,
    required this.entryType,
    required this.direction,
    required this.amountXof,
    required this.balanceAfter,
    this.description,
    this.createdAt,
  });

  final String id;
  final String entryType;
  final String direction;
  final int amountXof;
  final int balanceAfter;
  final String? description;
  final DateTime? createdAt;

  factory WalletLedgerEntry.fromJson(Map<String, dynamic> json) {
    return WalletLedgerEntry(
      id: json['id'] as String,
      entryType: json['entry_type'] as String,
      direction: json['direction'] as String,
      amountXof: (json['amount_xof'] as num).toInt(),
      balanceAfter: (json['balance_after'] as num).toInt(),
      description: json['description'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, entryType, amountXof];
}

class KycSubmission extends Equatable {
  const KycSubmission({
    required this.id,
    required this.userId,
    required this.fullLegalName,
    required this.nationalIdNumber,
    required this.status,
    this.city,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String fullLegalName;
  final String nationalIdNumber;
  final String status;
  final String? city;
  final DateTime? createdAt;

  factory KycSubmission.fromJson(Map<String, dynamic> json) {
    return KycSubmission(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      fullLegalName: json['full_legal_name'] as String,
      nationalIdNumber: json['national_id_number'] as String,
      status: json['status'] as String? ?? 'pending',
      city: json['city'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, status];
}

class FraudEvent extends Equatable {
  const FraudEvent({
    required this.id,
    required this.eventType,
    required this.severity,
    required this.resolved,
    this.userId,
    this.createdAt,
  });

  final String id;
  final String? userId;
  final String eventType;
  final String severity;
  final bool resolved;
  final DateTime? createdAt;

  factory FraudEvent.fromJson(Map<String, dynamic> json) {
    return FraudEvent(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      eventType: json['event_type'] as String,
      severity: json['severity'] as String? ?? 'medium',
      resolved: json['resolved'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [id, eventType, severity, resolved];
}

class FinancialReport extends Equatable {
  const FinancialReport({
    required this.grossSalesXof,
    required this.prizesPaidXof,
    required this.netHoldXof,
    required this.holdPercent,
    required this.withdrawalsXof,
    required this.ticketsSold,
    required this.activePlayers,
  });

  final int grossSalesXof;
  final int prizesPaidXof;
  final int netHoldXof;
  final double holdPercent;
  final int withdrawalsXof;
  final int ticketsSold;
  final int activePlayers;

  factory FinancialReport.fromJson(Map<String, dynamic> json) {
    return FinancialReport(
      grossSalesXof: (json['gross_sales_xof'] as num?)?.toInt() ?? 0,
      prizesPaidXof: (json['prizes_paid_xof'] as num?)?.toInt() ?? 0,
      netHoldXof: (json['net_hold_xof'] as num?)?.toInt() ?? 0,
      holdPercent: (json['hold_percent'] as num?)?.toDouble() ?? 0,
      withdrawalsXof: (json['withdrawals_xof'] as num?)?.toInt() ?? 0,
      ticketsSold: (json['tickets_sold'] as num?)?.toInt() ?? 0,
      activePlayers: (json['active_players'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [grossSalesXof, prizesPaidXof, netHoldXof];
}
