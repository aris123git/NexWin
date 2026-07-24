import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common/ui_kit.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingWithdrawalsAdminProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Admin ScratchWin'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Validation des retraits & conversions',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Approuvez ou refusez les demandes. Un refus restitue les points.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Demandes en attente'),
          const SizedBox(height: 10),
          pending.when(
            data: (list) {
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.verified_outlined,
                  title: 'File d\'attente vide',
                );
              }
              return Column(
                children: [
                  for (final w in list)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${Formatters.currency(w.amountXof)} · ${AppConstants.providerLabel(w.provider)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${w.phone} · ${w.amountPoints} pts'
                            '${w.adminNote != null ? ' · ${w.adminNote}' : ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(rewardRepositoryProvider)
                                        .reviewWithdrawal(
                                          requestId: w.id,
                                          approve: true,
                                          note: 'Payé / livré',
                                        );
                                    ref.invalidate(
                                      pendingWithdrawalsAdminProvider,
                                    );
                                    ref.invalidate(withdrawalsProvider);
                                  },
                                  child: const Text('Approuver'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await ref
                                        .read(rewardRepositoryProvider)
                                        .reviewWithdrawal(
                                          requestId: w.id,
                                          approve: false,
                                          note: 'Refusé',
                                        );
                                    ref.invalidate(
                                      pendingWithdrawalsAdminProvider,
                                    );
                                    ref.invalidate(withdrawalsProvider);
                                    ref.invalidate(userProfileProvider);
                                  },
                                  child: const Text('Refuser'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
            loading: () =>
                const CircularProgressIndicator(color: AppColors.gold),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => context.push('/company'),
            icon: const Icon(Icons.business_outlined),
            label: const Text('Espace entreprise'),
          ),
        ],
      ),
    );
  }
}
