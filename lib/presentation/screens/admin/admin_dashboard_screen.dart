import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/lottery_repository.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common/ui_kit.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingWithdrawalsAdminProvider);
    final report = ref.watch(financialReportProvider);
    final fraud = ref.watch(fraudEventsProvider);
    final kyc = ref.watch(pendingKycAdminProvider);

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Admin Loterie'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Rapports · retraits · KYC · fraude · lots',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          const SectionHeader(title: 'Rapport financier'),
          const SizedBox(height: 10),
          report.when(
            data: (r) => Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _Metric('Ventes brutes', Formatters.currency(r.grossSalesXof)),
                  _Metric('Lots payés', Formatters.currency(r.prizesPaidXof)),
                  _Metric('Hold net', Formatters.currency(r.netHoldXof)),
                  _Metric('Hold %', '${r.holdPercent} %'),
                  _Metric('Retraits', Formatters.currency(r.withdrawalsXof)),
                  _Metric('Tickets vendus', '${r.ticketsSold}'),
                  _Metric('Joueurs actifs', '${r.activePlayers}'),
                ],
              ),
            ),
            loading: () =>
                const CircularProgressIndicator(color: AppColors.gold),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Retraits en attente'),
          const SizedBox(height: 10),
          pending.when(
            data: (list) {
              if (list.isEmpty) {
                return const Text('Aucun retrait en attente',
                    style: TextStyle(color: AppColors.textMuted));
              }
              return Column(
                children: [
                  for (final w in list)
                    _AdminCard(
                      title:
                          '${Formatters.currency(w.amountXof)} · ${AppConstants.providerLabel(w.provider)}',
                      subtitle: '${w.phone} · ${w.adminNote ?? w.status}',
                      onApprove: () async {
                        await ref
                            .read(rewardRepositoryProvider)
                            .reviewWithdrawal(
                              requestId: w.id,
                              approve: true,
                              note: 'Payé',
                            );
                        ref.invalidate(pendingWithdrawalsAdminProvider);
                      },
                      onReject: () async {
                        await ref
                            .read(rewardRepositoryProvider)
                            .reviewWithdrawal(
                              requestId: w.id,
                              approve: false,
                              note: 'Refusé',
                            );
                        ref.invalidate(pendingWithdrawalsAdminProvider);
                        ref.invalidate(userProfileProvider);
                      },
                    ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'KYC en attente'),
          const SizedBox(height: 10),
          kyc.when(
            data: (list) {
              if (list.isEmpty) {
                return const Text('Aucun dossier KYC',
                    style: TextStyle(color: AppColors.textMuted));
              }
              return Column(
                children: [
                  for (final k in list)
                    _AdminCard(
                      title: k.fullLegalName,
                      subtitle: '${k.nationalIdNumber} · ${k.city ?? ''}',
                      onApprove: () async {
                        await ref.read(lotteryRepositoryProvider).reviewKyc(
                              submissionId: k.id,
                              approve: true,
                            );
                        ref.invalidate(pendingKycAdminProvider);
                      },
                      onReject: () async {
                        await ref.read(lotteryRepositoryProvider).reviewKyc(
                              submissionId: k.id,
                              approve: false,
                              note: 'Documents insuffisants',
                            );
                        ref.invalidate(pendingKycAdminProvider);
                      },
                    ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Alertes fraude'),
          const SizedBox(height: 10),
          fraud.when(
            data: (list) => Column(
              children: [
                for (final f in list)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: f.severity == 'high' || f.severity == 'critical'
                            ? AppColors.danger
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      '${f.severity.toUpperCase()} · ${f.eventType} · user ${f.userId ?? '—'}',
                    ),
                  ),
                if (list.isEmpty)
                  const Text('Aucune alerte ouverte',
                      style: TextStyle(color: AppColors.textMuted)),
              ],
            ),
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text('$e'),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => context.push('/company'),
            icon: const Icon(Icons.tune),
            label: const Text('Gérer lots & probabilités'),
          ),
          const SizedBox(height: 10),
          Text(
            'Journal d\'audit : table audit_logs (ticket.scratch, lottery.purchase, kyc, withdraw)',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.goldSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.title,
    required this.subtitle,
    required this.onApprove,
    required this.onReject,
  });

  final String title;
  final String subtitle;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onApprove,
                  child: const Text('Approuver'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  child: const Text('Refuser'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
