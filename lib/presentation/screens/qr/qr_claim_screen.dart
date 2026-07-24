import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/ui_kit.dart';

class QrClaimScreen extends ConsumerStatefulWidget {
  const QrClaimScreen({super.key});

  @override
  ConsumerState<QrClaimScreen> createState() => _QrClaimScreenState();
}

class _QrClaimScreenState extends ConsumerState<QrClaimScreen> {
  final _codeController = TextEditingController(text: 'MARINA-OUAGA-01');
  bool _loading = false;
  String? _result;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    setState(() {
      _loading = true;
      _result = null;
    });
    try {
      final res = await ref
          .read(ticketRepositoryProvider)
          .redeemQrCode(_codeController.text.trim());
      ref.invalidate(availableTicketsProvider);
      ref.invalidate(userProfileProvider);
      await ref.read(authControllerProvider.notifier).refreshProfile();
      setState(() {
        _result =
            '${res['tickets_granted']} ticket(s) · ${res['label'] ?? res['campaign_id']}';
      });
    } catch (e) {
      setState(() => _result = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('QR magasin'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(
            'Scannez ou saisissez le code caisse pour obtenir un ticket.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: 'MARINA-OUAGA-01',
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Exemple démo : MARINA-OUAGA-01',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [LengthLimitingTextInputFormatter(32)],
            decoration: const InputDecoration(
              hintText: 'Code QR / caisse',
              prefixIcon: Icon(Icons.qr_code_2_rounded),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading ? null : _redeem,
            child: Text(_loading ? 'Validation…' : 'Obtenir mon ticket'),
          ),
          if (_result != null) ...[
            const SizedBox(height: 16),
            Text(
              _result!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.goldSoft),
            ),
          ],
        ],
      ),
    );
  }
}
