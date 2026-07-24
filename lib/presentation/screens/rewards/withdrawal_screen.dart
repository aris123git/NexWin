import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class WithdrawalScreen extends ConsumerStatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  ConsumerState<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends ConsumerState<WithdrawalScreen> {
  final _amountController = TextEditingController(text: '500');
  final _phoneController = TextEditingController(text: '70123456');
  String _provider = 'orange_money';
  bool _loading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    setState(() => _loading = true);
    try {
      await ref.read(rewardRepositoryProvider).requestWithdrawal(
            amountPoints: amount,
            provider: _provider,
            phone: '+226${_phoneController.text.replaceAll(RegExp(r'\D'), '')}',
          );
      ref.invalidate(userProfileProvider);
      ref.invalidate(withdrawalsProvider);
      ref.invalidate(transactionsProvider);
      await ref.read(authControllerProvider.notifier).refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Demande envoyée — validation administrateur requise'),
          ),
        );
        context.pop();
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
    final withdrawals = ref.watch(withdrawalsProvider);
    final profile = ref.watch(userProfileProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Retrait Mobile Money'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          profile.when(
            data: (u) => Text(
              'Disponible : ${Formatters.points(u?.pointsBalance ?? 0)}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: AppColors.goldSoft),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 8),
          Text(
            'Minimum ${AppConstants.minWithdrawalPoints} pts · 1 pt = 1 F CFA · validation admin',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Text('Montant (points)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: '500'),
          ),
          const SizedBox(height: 16),
          Text('Opérateur', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AppConstants.mobileMoneyProviders.map((p) {
              final selected = _provider == p;
              return ChoiceChip(
                label: Text(AppConstants.providerLabel(p)),
                selected: selected,
                selectedColor: AppColors.gold.withValues(alpha: 0.25),
                labelStyle: TextStyle(
                  color: selected ? AppColors.goldSoft : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _provider = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text('Téléphone de réception',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            decoration: const InputDecoration(prefixText: '+226  '),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Demander le retrait'),
          ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Mes demandes'),
          const SizedBox(height: 10),
          withdrawals.when(
            data: (list) {
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Aucune demande',
                );
              }
              return Column(
                children: [
                  for (final w in list)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${Formatters.currency(w.amountXof)} · ${AppConstants.providerLabel(w.provider)}',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '${w.status} · ${w.phone}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
            loading: () => const CircularProgressIndicator(color: AppColors.gold),
            error: (e, _) => Text('$e'),
          ),
        ],
      ),
    );
  }
}
