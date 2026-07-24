class AppConstants {
  AppConstants._();

  static const scratchRevealThreshold = 0.55;
  static const scratchBrushRadius = 28.0;
  static const minScratchStrokePoints = 8;

  static const defaultCurrency = 'XOF';
  static const currencySymbol = 'F CFA';

  static const referralEnabled = true;
  static const pushEnabled = true;
  static const pointsToXofRate = 1; // 1 point = 1 XOF
  static const minWithdrawalPoints = 100;
  static const minCashWithdrawalXof = 500;
  static const dailySpendLimitXof = 50000;
  static const maxTicketsPerPurchase = 20;
  static const kycRequiredAboveXof = 100000;
  static const mobileMoneyProviders = [
    'orange_money',
    'moov_money',
    'wave',
  ];
  static const paymentProviders = [
    'orange_money',
    'moov_money',
    'wave',
    'card',
  ];

  static String providerLabel(String provider) {
    switch (provider) {
      case 'orange_money':
        return 'Orange Money';
      case 'moov_money':
        return 'Moov Money';
      case 'wave':
        return 'Wave';
      case 'card':
        return 'Carte bancaire';
      default:
        return provider;
    }
  }
}

enum RewardType {
  points,
  airtime,
  voucher,
  discount,
  physicalGift,
  promoLot;

  String get labelFr {
    switch (this) {
      case RewardType.points:
        return 'Points';
      case RewardType.airtime:
        return 'Crédit téléphonique';
      case RewardType.voucher:
        return 'Bon d\'achat';
      case RewardType.discount:
        return 'Réduction partenaire';
      case RewardType.physicalGift:
        return 'Cadeau physique';
      case RewardType.promoLot:
        return 'Lot promotionnel';
    }
  }

  static RewardType fromString(String value) {
    return RewardType.values.firstWhere(
      (e) => e.name == value || e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => RewardType.points,
    );
  }
}

enum TicketStatus {
  available,
  assigned,
  scratched,
  expired,
  voided;

  static TicketStatus fromString(String value) {
    return TicketStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TicketStatus.available,
    );
  }
}

enum CampaignStatus {
  draft,
  active,
  paused,
  ended;

  static CampaignStatus fromString(String value) {
    return CampaignStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CampaignStatus.draft,
    );
  }
}
