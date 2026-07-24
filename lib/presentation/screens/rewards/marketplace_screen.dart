import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class MarketplaceScreen extends ConsumerWidget {
  const MarketplaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final profile = ref.watch(userProfileProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Marketplace'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          profile.when(
            data: (u) => Text(
              'Solde : ${Formatters.points(u?.pointsBalance ?? 0)}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.goldSoft,
                  ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 6),
          Text(
            'Convertissez vos points en lots réels. Validation admin pour la livraison.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          catalog.when(
            data: (items) => Column(
              children: [
                for (var i = 0; i < items.length; i++)
                  _CatalogTile(
                    name: items[i].name,
                    subtitle:
                        '${items[i].type.labelFr} · ${items[i].partnerName ?? ''}',
                    points: items[i].pointsCost,
                    stock: items[i].stock,
                    index: i,
                    onConvert: () async {
                      try {
                        final res = await ref
                            .read(rewardRepositoryProvider)
                            .convertCatalogItem(items[i].id);
                        ref.invalidate(userProfileProvider);
                        ref.invalidate(catalogProvider);
                        ref.invalidate(withdrawalsProvider);
                        ref.invalidate(transactionsProvider);
                        await ref
                            .read(authControllerProvider.notifier)
                            .refreshProfile();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Demande envoyée : ${res['name']} (${res['points_spent']} pts)',
                              ),
                            ),
                          );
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
              ],
            ),
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
            error: (e, _) => Text('$e'),
          ),
        ],
      ),
    );
  }
}

class _CatalogTile extends StatelessWidget {
  const _CatalogTile({
    required this.name,
    required this.subtitle,
    required this.points,
    required this.stock,
    required this.index,
    required this.onConvert,
  });

  final String name;
  final String subtitle;
  final int points;
  final int stock;
  final int index;
  final VoidCallback onConvert;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Text(
                  '${Formatters.points(points)} · stock $stock',
                  style: const TextStyle(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: stock > 0 ? onConvert : null,
            child: const Text('Échanger'),
          ),
        ],
      ),
    ).animate(delay: (50 * index).ms).fadeIn();
  }
}
