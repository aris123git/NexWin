import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final tickets = ref.watch(availableTicketsProvider);
    final campaigns = ref.watch(activeCampaignsProvider);

    return GradientScaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.gold,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            ref.invalidate(userProfileProvider);
            ref.invalidate(availableTicketsProvider);
            ref.invalidate(activeCampaignsProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: profile.when(
                    data: (user) => _HomeHeader(user: user),
                    loading: () => const SizedBox(height: 72),
                    error: (_, __) => const BrandMark(size: 30),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
                  child: _HeroTicketBanner(
                    ticketCount: tickets.maybeWhen(
                      data: (list) => list.length,
                      orElse: () => 0,
                    ),
                    onScratch: () {
                      final list = tickets.valueOrNull;
                      if (list == null || list.isEmpty) return;
                      context.push('/scratch/${list.first.id}');
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 32, 20, 12),
                  child: SectionHeader(
                    title: 'Vos tickets',
                    subtitle: 'Grattez pour révéler votre lot',
                    actionLabel: 'Historique',
                    onAction: () => context.go('/rewards'),
                  ),
                ),
              ),
              tickets.when(
                data: (list) {
                  if (list.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.confirmation_number_outlined,
                        title: 'Aucun ticket disponible',
                        subtitle:
                            'Participez à une campagne partenaire pour en recevoir.',
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final ticket = list[index];
                        return _TicketTile(
                          ticket: ticket,
                          index: index,
                          onTap: () => context.push('/scratch/${ticket.id}'),
                        );
                      },
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.gold),
                    ),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: EmptyState(
                    icon: Icons.error_outline,
                    title: 'Impossible de charger',
                    subtitle: e.toString(),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 36, 20, 12),
                  child: SectionHeader(
                    title: 'Campagnes actives',
                    subtitle: 'Burkina Faso · bientôt Afrique de l\'Ouest',
                  ),
                ),
              ),
              campaigns.when(
                data: (list) => SliverToBoxAdapter(
                  child: SizedBox(
                    height: 188,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, i) => _CampaignCard(
                        campaign: list[i],
                        index: i,
                        onClaim: () async {
                          try {
                            final ticket = await ref
                                .read(ticketRepositoryProvider)
                                .claimCampaignTicket(list[i].id);
                            ref.invalidate(availableTicketsProvider);
                            ref.invalidate(userProfileProvider);
                            await ref
                                .read(authControllerProvider.notifier)
                                .refreshProfile();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Ticket ${ticket.code ?? ''} attribué',
                                  ),
                                ),
                              );
                              context.push('/scratch/${ticket.id}');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$e')),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ),
                ),
                loading: () => const SliverToBoxAdapter(child: SizedBox()),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/qr-claim'),
                          icon: const Icon(Icons.qr_code_2_rounded),
                          label: const Text('QR magasin'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/leaderboard'),
                          icon: const Icon(Icons.leaderboard_outlined),
                          label: const Text('Classement'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SpacedSliver(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}

class SpacedSliver extends StatelessWidget {
  const SpacedSliver({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) =>
      SliverToBoxAdapter(child: SizedBox(height: height));
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.user});
  final UserProfile? user;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandMark(size: 30),
              const SizedBox(height: 14),
              Text(
                user != null
                    ? 'Bonjour, ${user!.displayName.split(' ').first}'
                    : 'Bonjour',
                style: Theme.of(context).textTheme.headlineSmall,
              ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.15, end: 0),
              const SizedBox(height: 4),
              Text(
                'Prêt à gratter votre chance ?',
                style: Theme.of(context).textTheme.bodyMedium,
              ).animate().fadeIn(delay: 80.ms, duration: 450.ms),
            ],
          ),
        ),
        if (user != null) PointsChip(points: user!.pointsBalance),
      ],
    );
  }
}

class _HeroTicketBanner extends StatelessWidget {
  const _HeroTicketBanner({
    required this.ticketCount,
    required this.onScratch,
  });

  final int ticketCount;
  final VoidCallback onScratch;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A2F),
            Color(0xFF132A38),
            Color(0xFF2A2108),
          ],
        ),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ScratchWin',
            style: GoogleFonts.syne(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: AppColors.goldSoft,
              height: 1.05,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ticketCount > 0
                ? '$ticketCount ticket${ticketCount > 1 ? 's' : ''} à gratter'
                : 'Achetez un ticket et tentez votre chance',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Loterie numérique · paiement Mobile Money · gains portefeuille',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: ticketCount > 0 ? onScratch : () => context.push('/buy-tickets'),
              child: Text(
                ticketCount > 0 ? 'Gratter maintenant' : 'Acheter des tickets',
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push('/wallet'),
              child: const Text('Mon portefeuille'),
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 500.ms)
        .scale(begin: const Offset(0.97, 0.97), end: const Offset(1, 1));
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({
    required this.ticket,
    required this.index,
    required this.onTap,
  });

  final Ticket ticket;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.surface.withValues(alpha: 0.72),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: AppColors.gradientGold,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.confirmation_number_rounded,
                  color: AppColors.night,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ticket.campaignTitle ?? 'Ticket ScratchWin',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (ticket.companyName != null) ticket.companyName!,
                        if (ticket.code != null) ticket.code!,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (ticket.expiresAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Expire le ${Formatters.date(ticket.expiresAt!)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.sunsetSoft,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
            ],
          ),
        ),
      ),
    )
        .animate(delay: (80 * index).ms)
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.04, end: 0);
  }
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.campaign,
    required this.index,
    required this.onClaim,
  });

  final Campaign campaign;
  final int index;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: AppColors.gradientTicket,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            campaign.companyName ?? 'Partenaire',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            campaign.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          Text(
            '${campaign.remainingTickets} tickets restants',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onClaim,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text('Obtenir'),
            ),
          ),
        ],
      ),
    ).animate(delay: (60 * index).ms).fadeIn(duration: 400.ms);
  }
}
