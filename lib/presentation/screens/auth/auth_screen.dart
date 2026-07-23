import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repositories.dart';
import '../../widgets/common/ui_kit.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() => _loading = true);
    try {
      final phone =
          '${Env.defaultPhonePrefix}${_phoneController.text.replaceAll(RegExp(r'\D'), '')}';
      await ref.read(authRepositoryProvider).sendOtp(phone);
      setState(() => _otpSent = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    setState(() => _loading = true);
    try {
      final phone =
          '${Env.defaultPhonePrefix}${_phoneController.text.replaceAll(RegExp(r'\D'), '')}';
      await ref.read(authRepositoryProvider).verifyOtp(
            phone: phone,
            token: _otpController.text.trim(),
          );
      if (mounted) context.go('/');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      body: SafeArea(
        child: Padding(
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
                'Grattez. Gagnez. Au Burkina et bientôt partout en Afrique.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const Spacer(),
              Text(
                _otpSent ? 'Code OTP' : 'Numéro de téléphone',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (!_otpSent)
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
                )
              else
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(hintText: '123456'),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () async {
                        if (Env.demoMode) {
                          context.go('/');
                          return;
                        }
                        if (_otpSent) {
                          await _verify();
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
                    : Text(
                        Env.demoMode
                            ? 'Continuer en mode démo'
                            : (_otpSent ? 'Valider' : 'Recevoir le code'),
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                'Connexion sécurisée par OTP SMS',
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
