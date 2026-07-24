import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/lottery_repository.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  final _amountController = TextEditingController(text: '1000');
  final _destController = TextEditingController(text: '70123456');
  String _provider = 'orange_money';
  String _destType = 'mobile_money';
  bool _loading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _destController.dispose();
    super.dispose();
  }

  Future<void> _withdraw() async {
    setState(() => _loading = true);
    try {
      final amount = int.tryParse(_amountController.text.trim()) ?? 0;
      await ref.read(lotteryRepositoryProvider).requestCashWithdrawal(
            amountXof: amount,
            provider: _provider,
            destination: _destType == 'bank'
                ? _destController.text.trim()
                : '+226${_destController.text.replaceAll(RegExp(r'\D'), '')}',
            destinationType: _destType,
          );
      ref.invalidate(userProfileProvider);
      ref.invalidate(ledgerProvider);
      ref.invalidate(withdrawalsProvider);
      await ref.read(authControllerProvider.notifier).refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Demande de retrait envoyée — validation admin'),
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
    final profile = ref.watch(userProfileProvider);
    final ledger = ref.watch(ledgerProvider);
    final purchases = ref.watch(purchasesProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Portefeuille'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          profile.when(
            data: (u) => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: AppColors.gradientTicket,
                border:
                    Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Solde cash',
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Text(
                    Formatters.currency(u?.walletBalanceXof ?? 0),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: AppColors.goldSoft,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Dépensé ${Formatters.currency(u?.totalSpentXof ?? 0)} · '
                    'Gagné ${Formatters.currency(u?.totalWonXof ?? 0)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    'KYC · ${u?.kycStatus ?? 'none'} · Compte ${u?.accountStatus ?? 'active'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => context.push('/buy-tickets'),
                  child: const Text('Acheter'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.push('/kyc'),
                  child: const Text('KYC'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Retirer les gains'),
          const SizedBox(height: 10),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: 'Montant F CFA'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Mobile Money'),
                selected: _destType == 'mobile_money',
                onSelected: (_) => setState(() => _destType = 'mobile_money'),
              ),
              ChoiceChip(
                label: const Text('Banque'),
                selected: _destType == 'bank',
                onSelected: (_) => setState(() => _destType = 'bank'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: AppConstants.mobileMoneyProviders.map((p) {
              return ChoiceChip(
                label: Text(AppConstants.providerLabel(p)),
                selected: _provider == p,
                onSelected: (_) => setState(() => _provider = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _destController,
            decoration: InputDecoration(
              hintText: _destType == 'bank' ? 'IBAN / compte' : '70 00 00 00',
              prefixText: _destType == 'bank' ? null : '+226  ',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loading ? null : _withdraw,
            child: Text(_loading ? 'Envoi…' : 'Demander le retrait'),
          ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Mouvements portefeuille'),
          const SizedBox(height: 10),
          ledger.when(
            data: (list) => Column(
              children: [
                for (final e in list)
                  _Line(
                    title:
                        '${e.direction == 'credit' ? '+' : '-'}${Formatters.currency(e.amountXof)}',
                    subtitle: '${e.entryType} · ${e.description ?? ''}',
                  ),
              ],
            ),
            loading: () => const CircularProgressIndicator(color: AppColors.gold),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Historique des achats'),
          const SizedBox(height: 10),
          purchases.when(
            data: (list) => Column(
              children: [
                for (final p in list)
                  _Line(
                    title:
                        '${p.quantity} tickets · ${Formatters.currency(p.totalXof)}',
                    subtitle:
                        '${p.gameTitle ?? p.gameId} · ${AppConstants.providerLabel(p.provider)}',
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
