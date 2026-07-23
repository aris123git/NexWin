import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common/ui_kit.dart';
import '../../widgets/scratch_card/scratch_card.dart';

class ScratchScreen extends ConsumerStatefulWidget {
  const ScratchScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  ConsumerState<ScratchScreen> createState() => _ScratchScreenState();
}

class _ScratchScreenState extends ConsumerState<ScratchScreen> {
  late final ConfettiController _confetti;
  double _progress = 0;
  bool _startedDraw = false;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 2));
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final tickets = await ref.read(availableTicketsProvider.future);
    final ticket = tickets.cast<Ticket?>().firstWhere(
          (t) => t?.id == widget.ticketId,
          orElse: () => tickets.isNotEmpty
              ? tickets.first
              : Ticket(
                  id: widget.ticketId,
                  campaignId: 'demo',
                  status: TicketStatus.assigned,
                  campaignTitle: 'Ticket ScratchWin',
                  companyName: 'ScratchWin',
                  code: 'SW-DEMO',
                ),
        );
    if (ticket == null) return;
    ref.read(scratchControllerProvider.notifier).start(ticket);
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _onThreshold() async {
    if (_startedDraw) return;
    _startedDraw = true;
    await ref.read(scratchControllerProvider.notifier).revealSecurely();
    final result = ref.read(scratchControllerProvider)?.result;
    if (result?.isWinner == true) {
      _confetti.play();
    }
    ref.invalidate(availableTicketsProvider);
    ref.invalidate(userProfileProvider);
    ref.invalidate(userRewardsProvider);
    ref.invalidate(scratchHistoryProvider);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(scratchControllerProvider);
    final ticket = session?.ticket;
    final result = session?.result;
    final isDrawing = session?.isDrawing ?? false;

    return GradientScaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const BrandMark(size: 24),
      ),
      body: Stack(
        children: [
          if (ticket == null)
            const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          else
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      ticket.campaignTitle ?? 'Ticket à gratter',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ).animate().fadeIn().slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 6),
                    Text(
                      [
                        if (ticket.companyName != null) ticket.companyName!,
                        if (ticket.code != null) ticket.code!,
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 22),
                    Expanded(
                      child: AspectRatio(
                        aspectRatio: 0.78,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.gold.withValues(alpha: 0.12),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(4),
                          child: ScratchCard(
                            enabled: result == null && !isDrawing,
                            onProgress: (p) => setState(() => _progress = p),
                            onThresholdReached: _onThreshold,
                            child: ScratchRevealContent(
                              isLoading: isDrawing && result == null,
                              isWinner: result?.isWinner ?? false,
                              rewardTitle: result?.reward?.name,
                              rewardSubtitle: result?.message,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ProgressBar(progress: _progress),
                    const SizedBox(height: 10),
                    Text(
                      result == null
                          ? 'Grattez au moins 55 % de la surface'
                          : (result.isWinner
                              ? 'Gain validé côté serveur'
                              : 'Résultat validé · aucun gain'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (result != null) ...[
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          ref.read(scratchControllerProvider.notifier).clear();
                          context.go('/');
                        },
                        child: const Text('Retour à l\'accueil'),
                      ).animate().fadeIn().slideY(begin: 0.2, end: 0),
                    ],
                  ],
                ),
              ),
            ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.gold,
                AppColors.goldSoft,
                AppColors.sunset,
                AppColors.emeraldSoft,
              ],
              numberOfParticles: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress.clamp(0, 1),
            minHeight: 8,
            backgroundColor: AppColors.surfaceElevated,
            color: AppColors.gold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${(progress * 100).clamp(0, 100).toStringAsFixed(0)} %',
          style: GoogleFonts.manrope(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
