import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/env.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);

    return GradientScaffold(
      body: SafeArea(
        child: profile.when(
          data: (user) {
            if (user == null) {
              return const Center(child: Text('Non connecté'));
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
              children: [
                const BrandMark(size: 28),
                const SizedBox(height: 22),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: AppColors.surfaceElevated,
                      child: Text(
                        user.displayName.characters.first.toUpperCase(),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(color: AppColors.gold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.phoneBf(user.phone),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            'Rôle · ${user.role}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 400.ms),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _StatBlock(
                        label: 'Points',
                        value: '${user.pointsBalance}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatBlock(
                        label: 'Tickets',
                        value: '${user.ticketsAvailable}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const SectionHeader(title: 'Compte & lancement'),
                const SizedBox(height: 10),
                _ProfileTile(
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'Portefeuille loterie',
                  subtitle: Formatters.currency(user.walletBalanceXof),
                  onTap: () => context.push('/wallet'),
                ),
                _ProfileTile(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Acheter des tickets',
                  subtitle: 'Orange Money · Moov · Wave · Carte',
                  onTap: () => context.push('/buy-tickets'),
                ),
                _ProfileTile(
                  icon: Icons.badge_outlined,
                  title: 'Vérification KYC',
                  subtitle: 'Statut · ${user.kycStatus}',
                  onTap: () => context.push('/kyc'),
                ),
                _ProfileTile(
                  icon: Icons.card_giftcard_outlined,
                  title: 'Parrainage',
                  subtitle: user.referralCode ?? '—',
                  onTap: () async {
                    final code = user.referralCode ?? '';
                    await Clipboard.setData(ClipboardData(text: code));
                    await SharePlus.instance.share(
                      ShareParams(
                        text:
                            'Rejoins ScratchWin avec mon code $code et gagne des tickets !',
                      ),
                    );
                  },
                ),
                _ProfileTile(
                  icon: Icons.qr_code_2_rounded,
                  title: 'QR magasin',
                  subtitle: 'Obtenir un ticket en caisse',
                  onTap: () => context.push('/qr-claim'),
                ),
                _ProfileTile(
                  icon: Icons.leaderboard_outlined,
                  title: 'Classement',
                  subtitle: 'Top joueurs ScratchWin',
                  onTap: () => context.push('/leaderboard'),
                ),
                _ProfileTile(
                  icon: Icons.notifications_outlined,
                  title: 'Notifications push',
                  subtitle: AppConstants.pushEnabled
                      ? 'Enregistrer un token démo (FCM à brancher)'
                      : 'Désactivé',
                  onTap: () async {
                    await ref.read(authRepositoryProvider).registerPushToken(
                          token: 'demo-fcm-token-${user.id}',
                          platform: 'android',
                        );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Token push enregistré (stub FCM)',
                          ),
                        ),
                      );
                    }
                  },
                ),
                _ProfileTile(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Mobile Money',
                  subtitle: AppConstants.mobileMoneyProviders
                      .map(AppConstants.providerLabel)
                      .join(' · '),
                  onTap: () => context.push('/payments'),
                ),
                if (user.isCompanyAdmin)
                  _ProfileTile(
                    icon: Icons.business_outlined,
                    title: 'Espace entreprise',
                    subtitle: 'Campagnes, lots, statistiques',
                    onTap: () => context.push('/company'),
                  ),
                if (user.isAdmin)
                  _ProfileTile(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Admin ScratchWin',
                    subtitle: 'Validation retraits & conversions',
                    onTap: () => context.push('/admin'),
                  ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    await ref.read(authControllerProvider.notifier).signOut();
                    if (context.mounted) context.go('/auth');
                  },
                  child: const Text('Se déconnecter'),
                ),
                const SizedBox(height: 20),
                Text(
                  Env.demoMode
                      ? 'Mode démo · session locale · OTP Supabase prêt'
                      : 'Session Supabase active',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          ),
          error: (e, _) => Center(child: Text('$e')),
        ),
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  const _StatBlock({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.goldSoft,
                ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.gold, size: 22),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
    );
  }
}
