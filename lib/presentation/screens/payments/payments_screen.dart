import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common/ui_kit.dart';

class PaymentsScreen extends ConsumerStatefulWidget {
  const PaymentsScreen({super.key});

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen> {
  String _provider = 'orange_money';
  bool _loading = false;

  Future<void> _buyPack() async {
    setState(() => _loading = true);
    try {
      final intent = await ref.read(paymentRepositoryProvider).createIntent(
            provider: _provider,
            purpose: 'ticket_pack',
            amountXof: 500,
            phone: '+22670123456',
          );
      ref.invalidate(paymentsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Intent $_provider créé · ${intent.externalRef} (intégration API à brancher)',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final payments = ref.watch(paymentsProvider);
    final transactions = ref.watch(transactionsProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Paiements'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Orange Money · Moov Money · Wave',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Les intents sont créés côté serveur. Branchez les SDK opérateurs pour le checkout réel.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            children: AppConstants.mobileMoneyProviders.map((p) {
              return ChoiceChip(
                label: Text(AppConstants.providerLabel(p)),
                selected: _provider == p,
                selectedColor: AppColors.gold.withValues(alpha: 0.25),
                onSelected: (_) => setState(() => _provider = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading ? null : _buyPack,
            child: Text(
              _loading
                  ? 'Création…'
                  : 'Acheter un pack tickets (500 F CFA)',
            ),
          ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Intents Mobile Money'),
          const SizedBox(height: 10),
          payments.when(
            data: (list) => Column(
              children: [
                for (final p in list)
                  _Line(
                    title:
                        '${AppConstants.providerLabel(p.provider)} · ${Formatters.currency(p.amountXof)}',
                    subtitle: '${p.purpose} · ${p.status} · ${p.externalRef ?? ''}',
                  ),
              ],
            ),
            loading: () => const CircularProgressIndicator(color: AppColors.gold),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Historique transactions points'),
          const SizedBox(height: 10),
          transactions.when(
            data: (list) => Column(
              children: [
                for (final t in list)
                  _Line(
                    title:
                        '${t.direction == 'credit' ? '+' : '-'}${t.amount} pts',
                    subtitle: '${t.type} · ${t.description ?? ''}',
                  ),
              ],
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
