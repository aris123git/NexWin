import '../../core/constants/app_constants.dart';
import '../models/models.dart';

/// Données de démonstration mutables pour le mode DEMO_MODE.
class DemoData {
  DemoData._();

  static final now = DateTime.now();
  static bool sessionActive = false;

  static UserProfile user = UserProfile(
    id: 'demo-user-001',
    phone: '+22670123456',
    fullName: 'Aïcha Ouédraogo',
    pointsBalance: 2450,
    walletBalanceXof: 12500,
    ticketsAvailable: 3,
    referralCode: 'AICH226',
    role: 'admin', // démo : accès admin + entreprise
    kycStatus: 'verified',
    accountStatus: 'active',
    phoneVerified: true,
    totalSpentXof: 8400,
    totalWonXof: 15500,
    createdAt: now.subtract(const Duration(days: 42)),
  );

  static List<Campaign> campaigns = [
    Campaign(
      id: 'camp-orange',
      companyId: 'co-orange',
      title: 'Orange Faso · Grattez & Gagnez',
      description: 'Crédit téléphonique et bons d\'achat chaque jour.',
      companyName: 'Orange Burkina',
      totalTickets: 10000,
      remainingTickets: 6420,
      status: CampaignStatus.active,
      startsAt: now.subtract(const Duration(days: 10)),
      endsAt: now.add(const Duration(days: 50)),
    ),
    Campaign(
      id: 'camp-moov',
      companyId: 'co-moov',
      title: 'Moov Malin',
      description: 'Lots exclusifs pour les clients Moov Africa.',
      companyName: 'Moov Africa BF',
      totalTickets: 5000,
      remainingTickets: 2100,
      status: CampaignStatus.active,
      startsAt: now.subtract(const Duration(days: 5)),
      endsAt: now.add(const Duration(days: 25)),
    ),
    Campaign(
      id: 'camp-supermarche',
      companyId: 'co-marina',
      title: 'Marina Market Week-end',
      description: 'Bons d\'achat jusqu\'à 25 000 F CFA.',
      companyName: 'Marina Market',
      totalTickets: 2000,
      remainingTickets: 880,
      status: CampaignStatus.active,
      startsAt: now.subtract(const Duration(days: 2)),
      endsAt: now.add(const Duration(days: 12)),
    ),
  ];

  static List<Campaign> companyCampaigns = List.of(campaigns);

  static List<Ticket> availableTickets = [
    Ticket(
      id: 'tkt-001',
      campaignId: 'camp-orange',
      userId: user.id,
      code: 'SW-OR-7K2M',
      status: TicketStatus.assigned,
      campaignTitle: 'Orange Faso · Grattez & Gagnez',
      companyName: 'Orange Burkina',
      assignedAt: now.subtract(const Duration(hours: 3)),
      expiresAt: now.add(const Duration(days: 7)),
    ),
    Ticket(
      id: 'tkt-002',
      campaignId: 'camp-moov',
      userId: user.id,
      code: 'SW-MV-9P4Q',
      status: TicketStatus.assigned,
      campaignTitle: 'Moov Malin',
      companyName: 'Moov Africa BF',
      assignedAt: now.subtract(const Duration(hours: 8)),
      expiresAt: now.add(const Duration(days: 5)),
    ),
    Ticket(
      id: 'tkt-003',
      campaignId: 'camp-supermarche',
      userId: user.id,
      code: 'SW-MM-3X8R',
      status: TicketStatus.assigned,
      campaignTitle: 'Marina Market Week-end',
      companyName: 'Marina Market',
      assignedAt: now.subtract(const Duration(days: 1)),
      expiresAt: now.add(const Duration(days: 3)),
    ),
  ];

  static List<Reward> campaignRewards = const [
    Reward(
      id: 'rw-points-50',
      campaignId: 'camp-orange',
      name: '50 points ScratchWin',
      type: RewardType.points,
      quantityTotal: 5000,
      quantityRemaining: 4200,
      probabilityWeight: 45,
      valuePoints: 50,
    ),
    Reward(
      id: 'rw-airtime-500',
      campaignId: 'camp-orange',
      name: 'Crédit 500 F CFA',
      type: RewardType.airtime,
      quantityTotal: 1000,
      quantityRemaining: 640,
      probabilityWeight: 25,
      valueAmount: 500,
    ),
    Reward(
      id: 'rw-voucher-2000',
      campaignId: 'camp-orange',
      name: 'Bon d\'achat 2 000 F',
      type: RewardType.voucher,
      quantityTotal: 200,
      quantityRemaining: 120,
      probabilityWeight: 12,
      valueAmount: 2000,
      partnerName: 'Marina Market',
    ),
    Reward(
      id: 'rw-discount',
      campaignId: 'camp-orange',
      name: 'Réduction 15% partenaire',
      type: RewardType.discount,
      quantityTotal: 300,
      quantityRemaining: 210,
      probabilityWeight: 10,
      partnerName: 'Chez Awa Fashion',
    ),
    Reward(
      id: 'rw-gift',
      campaignId: 'camp-orange',
      name: 'T-shirt Orange édition limitée',
      type: RewardType.physicalGift,
      quantityTotal: 50,
      quantityRemaining: 28,
      probabilityWeight: 5,
    ),
    Reward(
      id: 'rw-jackpot',
      campaignId: 'camp-orange',
      name: 'Jackpot 50 000 F CFA',
      type: RewardType.promoLot,
      quantityTotal: 5,
      quantityRemaining: 2,
      probabilityWeight: 1,
      valueAmount: 50000,
    ),
  ];

  static List<UserReward> userRewards = [
    UserReward(
      id: 'ur-1',
      userId: user.id,
      rewardId: 'rw-airtime-500',
      status: 'claimed',
      rewardName: 'Crédit 500 F CFA',
      rewardType: RewardType.airtime,
      valueAmount: 500,
      createdAt: now.subtract(const Duration(days: 2)),
      claimedAt: now.subtract(const Duration(days: 2)),
    ),
    UserReward(
      id: 'ur-2',
      userId: user.id,
      rewardId: 'rw-points-50',
      status: 'credited',
      rewardName: '50 points ScratchWin',
      rewardType: RewardType.points,
      valuePoints: 50,
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    UserReward(
      id: 'ur-3',
      userId: user.id,
      rewardId: 'rw-voucher-2000',
      status: 'pending',
      rewardName: 'Bon d\'achat 2 000 F',
      rewardType: RewardType.voucher,
      valueAmount: 2000,
      createdAt: now.subtract(const Duration(days: 1)),
    ),
  ];

  static List<ScratchHistoryItem> history = [
    ScratchHistoryItem(
      id: 'sh-1',
      ticketId: 'tkt-old-1',
      userId: user.id,
      isWinner: true,
      campaignTitle: 'Orange Faso · Grattez & Gagnez',
      rewardName: 'Crédit 500 F CFA',
      createdAt: now.subtract(const Duration(days: 2)),
    ),
    ScratchHistoryItem(
      id: 'sh-2',
      ticketId: 'tkt-old-2',
      userId: user.id,
      isWinner: true,
      campaignTitle: 'Moov Malin',
      rewardName: '50 points ScratchWin',
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    ScratchHistoryItem(
      id: 'sh-3',
      ticketId: 'tkt-old-3',
      userId: user.id,
      isWinner: false,
      campaignTitle: 'Marina Market Week-end',
      createdAt: now.subtract(const Duration(days: 6)),
    ),
  ];

  static List<Partner> partners = const [
    Partner(
      id: 'p1',
      name: 'Marina Market',
      category: 'Supermarché',
      description: 'Épicerie & maison · Ouagadougou',
      city: 'Ouagadougou',
    ),
    Partner(
      id: 'p2',
      name: 'Chez Awa Fashion',
      category: 'Mode',
      description: 'Prêt-à-porter contemporain',
      city: 'Ouagadougou',
    ),
    Partner(
      id: 'p3',
      name: 'TotalEnergies BF',
      category: 'Énergie',
      description: 'Carburant & boutique station',
      city: 'National',
    ),
    Partner(
      id: 'p4',
      name: 'Canal+ Burkina',
      category: 'Divertissement',
      description: 'Abonnements TV & packs',
      city: 'National',
    ),
    Partner(
      id: 'p5',
      name: 'Pharmacie de la Paix',
      category: 'Santé',
      description: 'Médicaments & parapharmacie',
      city: 'Bobo-Dioulasso',
    ),
  ];

  static List<CatalogItem> catalog = const [
    CatalogItem(
      id: 'cat-1',
      name: 'Crédit Orange 500 F',
      description: 'Recharge téléphonique Orange',
      type: RewardType.airtime,
      pointsCost: 500,
      valueAmount: 500,
      partnerName: 'Orange Burkina',
      stock: 200,
    ),
    CatalogItem(
      id: 'cat-2',
      name: 'Bon Marina 2 000 F',
      description: 'Valable en magasin Ouagadougou',
      type: RewardType.voucher,
      pointsCost: 2000,
      valueAmount: 2000,
      partnerName: 'Marina Market',
      stock: 80,
    ),
    CatalogItem(
      id: 'cat-3',
      name: 'Réduction 15% Chez Awa',
      description: 'Sur votre prochain achat mode',
      type: RewardType.discount,
      pointsCost: 800,
      partnerName: 'Chez Awa Fashion',
      stock: 150,
    ),
    CatalogItem(
      id: 'cat-4',
      name: 'Cash Wave 5 000 F',
      description: 'Retrait via Wave après validation',
      type: RewardType.promoLot,
      pointsCost: 5000,
      valueAmount: 5000,
      partnerName: 'Wave',
      stock: 40,
    ),
  ];

  static List<WithdrawalRequest> withdrawals = [
    WithdrawalRequest(
      id: 'wd-1',
      userId: user.id,
      amountPoints: 1000,
      amountXof: 1000,
      provider: 'orange_money',
      phone: '+22670123456',
      status: 'pending',
      createdAt: now.subtract(const Duration(hours: 5)),
    ),
  ];

  static List<WalletTransaction> transactions = [
    WalletTransaction(
      id: 'tx-1',
      userId: user.id,
      type: 'scratch_win_points',
      amount: 50,
      direction: 'credit',
      description: 'Gain ticket SW-OR-OLD',
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    WalletTransaction(
      id: 'tx-2',
      userId: user.id,
      type: 'withdrawal_hold',
      amount: 1000,
      direction: 'debit',
      description: 'Demande de retrait Orange Money',
      createdAt: now.subtract(const Duration(hours: 5)),
    ),
  ];

  static List<PaymentIntent> payments = [
    PaymentIntent(
      id: 'pay-1',
      provider: 'wave',
      purpose: 'ticket_pack',
      amountXof: 500,
      status: 'succeeded',
      phone: '+22670123456',
      externalRef: 'SWPAY-DEMO-001',
      createdAt: now.subtract(const Duration(days: 3)),
    ),
  ];

  static List<LeaderboardEntry> leaderboard = [
    LeaderboardEntry(
      id: user.id,
      displayName: user.displayName,
      pointsBalance: user.pointsBalance,
      rank: 1,
    ),
    const LeaderboardEntry(
      id: 'u2',
      displayName: 'Ibrahim S.',
      pointsBalance: 2100,
      rank: 2,
    ),
    const LeaderboardEntry(
      id: 'u3',
      displayName: 'Fatou K.',
      pointsBalance: 1875,
      rank: 3,
    ),
    const LeaderboardEntry(
      id: 'u4',
      displayName: 'Moussa T.',
      pointsBalance: 1520,
      rank: 4,
    ),
    const LeaderboardEntry(
      id: 'u5',
      displayName: 'Salimata B.',
      pointsBalance: 980,
      rank: 5,
    ),
  ];

  static List<LotteryGame> lotteryGames = const [
    LotteryGame(
      id: 'game-sahel',
      slug: 'sahel-gold',
      title: 'Sahel Gold',
      description:
          'Loterie ScratchWin · ticket 200 F CFA · gains jusqu\'à 50 000 F',
      ticketPriceXof: 200,
      campaignId: 'camp-orange',
      maxTicketsPerUserDay: 50,
    ),
    LotteryGame(
      id: 'game-jackpot',
      slug: 'jackpot-ouaga',
      title: 'Jackpot Ouaga',
      description:
          'Ticket premium 500 F CFA · plus de chances sur les gros lots',
      ticketPriceXof: 500,
      campaignId: 'camp-orange',
      maxTicketsPerUserDay: 20,
    ),
  ];

  static List<TicketPurchase> purchases = [
    TicketPurchase(
      id: 'pur-1',
      userId: user.id,
      gameId: 'game-sahel',
      quantity: 5,
      unitPriceXof: 200,
      totalXof: 1000,
      provider: 'orange_money',
      status: 'completed',
      ticketIds: const ['tkt-001', 'tkt-002'],
      gameTitle: 'Sahel Gold',
      createdAt: now.subtract(const Duration(days: 1)),
    ),
  ];

  static List<WalletLedgerEntry> ledger = [
    WalletLedgerEntry(
      id: 'led-1',
      entryType: 'scratch_win',
      direction: 'credit',
      amountXof: 500,
      balanceAfter: 12500,
      description: 'Gain loterie · Crédit 500 F CFA',
      createdAt: now.subtract(const Duration(days: 2)),
    ),
    WalletLedgerEntry(
      id: 'led-2',
      entryType: 'ticket_purchase',
      direction: 'debit',
      amountXof: 1000,
      balanceAfter: 12000,
      description: 'Achat 5 ticket(s) · Sahel Gold',
      createdAt: now.subtract(const Duration(days: 1)),
    ),
  ];

  static List<KycSubmission> kycSubmissions = [
    KycSubmission(
      id: 'kyc-1',
      userId: user.id,
      fullLegalName: 'Aïcha Ouédraogo',
      nationalIdNumber: 'B123456789',
      status: 'verified',
      city: 'Ouagadougou',
      createdAt: now.subtract(const Duration(days: 30)),
    ),
  ];

  static List<FraudEvent> fraudEvents = [
    FraudEvent(
      id: 'fr-1',
      userId: 'u-suspect',
      eventType: 'rapid_purchases',
      severity: 'high',
      resolved: false,
      createdAt: now.subtract(const Duration(hours: 2)),
    ),
  ];

  static ScratchResult demoScratch(String ticketId) {
    final rewards = campaignRewards
        .where((r) => r.quantityRemaining > 0)
        .toList(growable: false);
    const noWinWeight = 30.0;
    final totalWeight =
        rewards.fold<double>(0, (s, r) => s + r.probabilityWeight) +
            noWinWeight;

    final roll = DateTime.now().microsecondsSinceEpoch % 10000 / 10000.0;
    var cumulative = 0.0;
    for (final reward in rewards) {
      cumulative += reward.probabilityWeight / totalWeight;
      if (roll <= cumulative) {
        final cash = reward.valueAmount?.toInt() ?? 0;
        if (cash > 0) {
          user = user.copyWith(
            walletBalanceXof: user.walletBalanceXof + cash,
            totalWonXof: user.totalWonXof + cash,
          );
        }
        return ScratchResult(
          ticketId: ticketId,
          isWinner: true,
          reward: reward,
          pointsAwarded: reward.valuePoints ?? 0,
          cashAwarded: cash,
          walletBalanceXof: user.walletBalanceXof,
          message: cash > 0
              ? 'Félicitations ! $cash F CFA crédités sur votre portefeuille'
              : 'Félicitations ! Vous avez gagné ${reward.name}',
        );
      }
    }

    return ScratchResult(
      ticketId: ticketId,
      isWinner: false,
      message: 'Pas de gain cette fois — retentez votre chance !',
    );
  }
}
