import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  final _referralController = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  String get _phone {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    return '${Env.defaultPhonePrefix}$digits';
  }

  Future<void> _sendOtp() async {
    if (_phoneController.text.replaceAll(RegExp(r'\D'), '').length != 8) {
      setState(() => _error = 'Entrez un numéro burkinabè à 8 chiffres');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendOtp(_phone);
      setState(() => _otpSent = true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await ref.read(authRepositoryProvider).verifyOtp(
            phone: _phone,
            token: _otpController.text.trim().isEmpty
                ? '000000'
                : _otpController.text.trim(),
            fullName: _nameController.text.trim().isEmpty
                ? null
                : _nameController.text.trim(),
            referralCode: _referralController.text.trim().isEmpty
                ? null
                : _referralController.text.trim(),
          );
      await ref.read(authControllerProvider.notifier).markAuthenticated(profile);
      if (mounted) context.go('/');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueDemo() async {
    setState(() => _loading = true);
    try {
      final profile = await ref.read(authRepositoryProvider).verifyOtp(
            phone: '+22670123456',
            token: '000000',
            fullName: 'Aïcha Ouédraogo',
          );
      await ref.read(authControllerProvider.notifier).markAuthenticated(profile);
      if (mounted) context.go('/');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BrandMark(size: 36),
              const SizedBox(height: 28),
              Text(
                'ScratchWin',
                style: GoogleFonts.syne(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldSoft,
                  height: 1,
                ),
              ).animate().fadeIn().slideY(begin: 0.12, end: 0),
              const SizedBox(height: 10),
              Text(
                'Connexion OTP · profil créé automatiquement · session sécurisée',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 36),
              if (!_otpSent) ...[
                Text('Numéro de téléphone',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  decoration: const InputDecoration(
                    prefixText: '+226  ',
                    hintText: '70 00 00 00',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Prénom / nom (optionnel)',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _referralController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Code parrainage (optionnel)',
                  ),
                ),
              ] else ...[
                Text('Code OTP reçu par SMS',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(
                    hintText: Env.demoMode ? '000000 (démo)' : '123456',
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _otpSent = false),
                  child: const Text('Changer de numéro'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () async {
                        if (_otpSent) {
                          await _verify();
                        } else if (Env.demoMode) {
                          // En démo on envoie quand même vers l'étape OTP
                          setState(() => _otpSent = true);
                        } else {
                          await _sendOtp();
                        }
                      },
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_otpSent ? 'Valider & entrer' : 'Recevoir le code'),
              ),
              if (Env.demoMode) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _loading ? null : _continueDemo,
                  child: const Text('Continuer en mode démo'),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                Env.demoMode
                    ? 'Mode démo · session locale · branchez Supabase Auth (Phone) pour la prod'
                    : 'Connexion sécurisée par OTP SMS Supabase',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
