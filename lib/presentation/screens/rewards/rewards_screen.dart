import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common/ui_kit.dart';

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewards = ref.watch(userRewardsProvider);
    final history = ref.watch(scratchHistoryProvider);
    final profile = ref.watch(userProfileProvider);

    return GradientScaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: [
            const BrandMark(size: 28),
            const SizedBox(height: 18),
            Text(
              'Récompenses',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Convertissez vos points ou réclamez vos lots',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            profile.when(
              data: (user) => Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: AppColors.gradientTicket,
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Solde points',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.points(user?.pointsBalance ?? 0),
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(color: AppColors.goldSoft),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push('/marketplace'),
                      child: const Text('Convertir'),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.push('/withdraw'),
                    child: const Text('Retrait'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.push('/payments'),
                    child: const Text('Paiements'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const SectionHeader(title: 'Mes gains'),
            const SizedBox(height: 12),
            rewards.when(
              data: (list) {
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.card_giftcard_outlined,
                    title: 'Aucun gain pour l\'instant',
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < list.length; i++)
                      _RewardTile(
                        title: list[i].rewardName ?? 'Récompense',
                        subtitle: list[i].rewardType?.labelFr ?? '',
                        status: list[i].status,
                        trailing: list[i].valueAmount != null
                            ? Formatters.currency(list[i].valueAmount!)
                            : (list[i].valuePoints != null
                                ? Formatters.points(list[i].valuePoints!)
                                : null),
                        index: i,
                      ),
                  ],
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.gold),
              ),
              error: (e, _) => Text('$e'),
            ),
            const SizedBox(height: 28),
            const SectionHeader(title: 'Historique des grattages'),
            const SizedBox(height: 12),
            history.when(
              data: (list) {
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.history,
                    title: 'Aucun grattage enregistré',
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < list.length; i++)
                      _RewardTile(
                        title: list[i].campaignTitle ?? 'Campagne',
                        subtitle: list[i].isWinner
                            ? (list[i].rewardName ?? 'Gain')
                            : 'Sans gain',
                        status: list[i].isWinner ? 'gagné' : 'perdu',
                        trailing: list[i].createdAt != null
                            ? Formatters.date(list[i].createdAt!)
                            : null,
                        index: i,
                        win: list[i].isWinner,
                      ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 24),
            Text(
              'Types de lots : ${RewardType.values.map((e) => e.labelFr).join(' · ')}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.index,
    this.trailing,
    this.win,
  });

  final String title;
  final String subtitle;
  final String status;
  final String? trailing;
  final int index;
  final bool? win;

  @override
  Widget build(BuildContext context) {
    final accent = win == false
        ? AppColors.textMuted
        : (win == true ? AppColors.gold : AppColors.emeraldSoft);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 42,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '$subtitle · $status',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w700,
                  ),
            ),
        ],
      ),
    ).animate(delay: (50 * index).ms).fadeIn(duration: 350.ms);
  }
}
