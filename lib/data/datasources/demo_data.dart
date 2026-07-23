import '../../core/constants/app_constants.dart';
import '../models/models.dart';

/// Données de démonstration pour le mode DEMO_MODE (sans backend).
class DemoData {
  DemoData._();

  static final now = DateTime.now();

  static UserProfile get user => UserProfile(
        id: 'demo-user-001',
        phone: '+22670123456',
        fullName: 'Aïcha Ouédraogo',
        pointsBalance: 2450,
        ticketsAvailable: 3,
        referralCode: 'AICH226',
        createdAt: now.subtract(const Duration(days: 42)),
      );

  static List<Campaign> get campaigns => [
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

  static List<Ticket> get availableTickets => [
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

  static List<Reward> get campaignRewards => [
        const Reward(
          id: 'rw-points-50',
          campaignId: 'camp-orange',
          name: '50 points ScratchWin',
          type: RewardType.points,
          quantityTotal: 5000,
          quantityRemaining: 4200,
          probabilityWeight: 45,
          valuePoints: 50,
        ),
        const Reward(
          id: 'rw-airtime-500',
          campaignId: 'camp-orange',
          name: 'Crédit 500 F CFA',
          type: RewardType.airtime,
          quantityTotal: 1000,
          quantityRemaining: 640,
          probabilityWeight: 25,
          valueAmount: 500,
        ),
        const Reward(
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
        const Reward(
          id: 'rw-discount',
          campaignId: 'camp-orange',
          name: 'Réduction 15% partenaire',
          type: RewardType.discount,
          quantityTotal: 300,
          quantityRemaining: 210,
          probabilityWeight: 10,
          partnerName: 'Chez Awa Fashion',
        ),
        const Reward(
          id: 'rw-gift',
          campaignId: 'camp-orange',
          name: 'T-shirt Orange édition limitée',
          type: RewardType.physicalGift,
          quantityTotal: 50,
          quantityRemaining: 28,
          probabilityWeight: 5,
        ),
        const Reward(
          id: 'rw-jackpot',
          campaignId: 'camp-orange',
          name: 'Jackpot 50 000 F CFA',
          type: RewardType.promoLot,
          quantityTotal: 5,
          quantityRemaining: 2,
          probabilityWeight: 1,
          valueAmount: 50000,
        ),
        // "no win" is handled server-side via residual weight
      ];

  static List<UserReward> get userRewards => [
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

  static List<ScratchHistoryItem> get history => [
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
          rewardName: null,
          createdAt: now.subtract(const Duration(days: 6)),
        ),
      ];

  static List<Partner> get partners => const [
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

  /// Tirage local pondéré (uniquement pour la démo — production = serveur).
  static ScratchResult demoScratch(String ticketId) {
    final rewards = campaignRewards
        .where((r) => r.quantityRemaining > 0)
        .toList(growable: false);
    final noWinWeight = 30.0;
    final totalWeight =
        rewards.fold<double>(0, (s, r) => s + r.probabilityWeight) +
            noWinWeight;

    final roll = DateTime.now().microsecondsSinceEpoch % 10000 / 10000.0;
    var cumulative = 0.0;
    for (final reward in rewards) {
      cumulative += reward.probabilityWeight / totalWeight;
      if (roll <= cumulative) {
        return ScratchResult(
          ticketId: ticketId,
          isWinner: true,
          reward: reward,
          pointsAwarded: reward.valuePoints ?? 0,
          message: 'Félicitations ! Vous avez gagné ${reward.name}',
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
