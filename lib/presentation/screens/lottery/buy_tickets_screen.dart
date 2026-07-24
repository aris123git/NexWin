import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/lottery_repository.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class BuyTicketsScreen extends ConsumerStatefulWidget {
  const BuyTicketsScreen({super.key});

  @override
  ConsumerState<BuyTicketsScreen> createState() => _BuyTicketsScreenState();
}

class _BuyTicketsScreenState extends ConsumerState<BuyTicketsScreen> {
  LotteryGame? _game;
  int _quantity = 1;
  String _provider = 'orange_money';
  bool _loading = false;

  Future<void> _purchase() async {
    final game = _game;
    if (game == null) return;
    setState(() => _loading = true);
    try {
      final result = await ref.read(lotteryRepositoryProvider).purchaseTickets(
            gameId: game.id,
            quantity: _quantity,
            provider: _provider,
          );
      ref.invalidate(availableTicketsProvider);
      ref.invalidate(userProfileProvider);
      ref.invalidate(purchasesProvider);
      ref.invalidate(ledgerProvider);
      await ref.read(authControllerProvider.notifier).refreshProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message ?? 'Tickets achetés')),
      );
      if (result.ticketIds.isNotEmpty) {
        context.push('/scratch/${result.ticketIds.first}');
      } else {
        context.go('/');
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
    final games = ref.watch(lotteryGamesProvider);
    final total = (_game?.ticketPriceXof ?? 0) * _quantity;

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Acheter des tickets'),
      ),
      body: games.when(
        data: (list) {
          _game ??= list.isNotEmpty ? list.first : null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Text(
                'Loterie numérique ScratchWin',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Paiement Orange Money, Moov Money, Wave ou carte · tickets générés côté serveur',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Choisir un jeu'),
              const SizedBox(height: 10),
              for (final g in list)
                _GameChoice(
                  game: g,
                  selected: _game?.id == g.id,
                  onTap: () => setState(() => _game = g),
                ),
              const SizedBox(height: 20),
              Text('Quantité (max ${AppConstants.maxTicketsPerPurchase})',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    onPressed: _quantity > 1
                        ? () => setState(() => _quantity--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppColors.gold,
                  ),
                  Text(
                    '$_quantity',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  IconButton(
                    onPressed: _quantity < AppConstants.maxTicketsPerPurchase
                        ? () => setState(() => _quantity++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppColors.gold,
                  ),
                  const Spacer(),
                  Text(
                    Formatters.currency(total),
                    style: const TextStyle(
                      color: AppColors.goldSoft,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Moyen de paiement',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.paymentProviders.map((p) {
                  return ChoiceChip(
                    label: Text(AppConstants.providerLabel(p)),
                    selected: _provider == p,
                    selectedColor: AppColors.gold.withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _provider = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text(
                'Limite journalière : ${Formatters.currency(AppConstants.dailySpendLimitXof)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading || _game == null ? null : _purchase,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('Payer ${Formatters.currency(total)}'),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.gold),
        ),
        error: (e, _) => Center(child: Text('$e')),
      ),
    );
  }
}

class _GameChoice extends StatelessWidget {
  const _GameChoice({
    required this.game,
    required this.selected,
    required this.onTap,
  });

  final LotteryGame game;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AppColors.surface.withValues(alpha: 0.7),
          border: Border.all(
            color: selected ? AppColors.gold : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(game.title, style: Theme.of(context).textTheme.titleMedium),
            if (game.description != null) ...[
              const SizedBox(height: 4),
              Text(game.description!,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            Text(
              '${Formatters.currency(game.ticketPriceXof)} / ticket',
              style: const TextStyle(
                color: AppColors.goldSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}
