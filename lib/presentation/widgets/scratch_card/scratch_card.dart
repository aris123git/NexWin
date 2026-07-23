import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';

typedef ScratchProgressCallback = void Function(double progress);
typedef ScratchCompletedCallback = void Function();

/// Zone de grattage réaliste au doigt (CustomPainter + Path).
class ScratchCard extends StatefulWidget {
  const ScratchCard({
    super.key,
    required this.child,
    this.cover,
    this.brushRadius = AppConstants.scratchBrushRadius,
    this.revealThreshold = AppConstants.scratchRevealThreshold,
    this.enabled = true,
    this.onProgress,
    this.onThresholdReached,
    this.onCompleted,
  });

  final Widget child;
  final Widget? cover;
  final double brushRadius;
  final double revealThreshold;
  final bool enabled;
  final ScratchProgressCallback? onProgress;
  final VoidCallback? onThresholdReached;
  final ScratchCompletedCallback? onCompleted;

  @override
  State<ScratchCard> createState() => _ScratchCardState();
}

class _ScratchCardState extends State<ScratchCard>
    with SingleTickerProviderStateMixin {
  final List<List<Offset>> _strokes = [];
  bool _thresholdReached = false;
  bool _fullyRevealed = false;
  Size? _lastSize;

  late final AnimationController _revealController;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails details) {
    if (!widget.enabled || _fullyRevealed) return;
    HapticFeedback.selectionClick();
    setState(() => _strokes.add([details.localPosition]));
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!widget.enabled || _fullyRevealed || _strokes.isEmpty) return;
    setState(() => _strokes.last.add(details.localPosition));
    _estimateProgress();
  }

  void _onPanEnd(DragEndDetails details) {
    if (!widget.enabled || _fullyRevealed) return;
    _estimateProgress();
  }

  /// Estimation approximative de la surface grattée via grille.
  void _estimateProgress() {
    final size = _lastSize;
    if (size == null || size.width == 0 || size.height == 0) return;

    const cols = 24;
    const rows = 16;
    final hit = List.generate(rows, (_) => List.filled(cols, false));
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final r = widget.brushRadius;

    for (final stroke in _strokes) {
      for (final p in stroke) {
        final minC = math.max(0, ((p.dx - r) / cellW).floor());
        final maxC = math.min(cols - 1, ((p.dx + r) / cellW).ceil());
        final minR = math.max(0, ((p.dy - r) / cellH).floor());
        final maxR = math.min(rows - 1, ((p.dy + r) / cellH).ceil());
        for (var row = minR; row <= maxR; row++) {
          for (var col = minC; col <= maxC; col++) {
            final cx = (col + 0.5) * cellW;
            final cy = (row + 0.5) * cellH;
            if ((Offset(cx, cy) - p).distance <= r) {
              hit[row][col] = true;
            }
          }
        }
      }
    }

    var count = 0;
    for (final row in hit) {
      for (final v in row) {
        if (v) count++;
      }
    }
    final progress = count / (cols * rows);
    widget.onProgress?.call(progress);

    if (!_thresholdReached && progress >= widget.revealThreshold) {
      _thresholdReached = true;
      widget.onThresholdReached?.call();
      _autoReveal();
    }
  }

  Future<void> _autoReveal() async {
    HapticFeedback.mediumImpact();
    await _revealController.forward();
    if (!mounted) return;
    setState(() => _fullyRevealed = true);
    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _lastSize = Size(constraints.maxWidth, constraints.maxHeight);

        return ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              if (!_fullyRevealed)
                FadeTransition(
                  opacity: Tween<double>(begin: 1, end: 0).animate(
                    CurvedAnimation(
                      parent: _revealController,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: CustomPaint(
                      painter: _ScratchPainter(
                        strokes: _strokes,
                        brushRadius: widget.brushRadius,
                        coverBuilder: widget.cover,
                      ),
                      child: widget.cover ?? const _DefaultScratchCover(),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ScratchPainter extends CustomPainter {
  _ScratchPainter({
    required this.strokes,
    required this.brushRadius,
    this.coverBuilder,
  });

  final List<List<Offset>> strokes;
  final double brushRadius;
  final Widget? coverBuilder;

  @override
  void paint(Canvas canvas, Size size) {
    // Le cover est peint via le child; on applique un mask "clear" dessus.
    final clearPaint = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = brushRadius * 2;

    canvas.saveLayer(Offset.zero & size, Paint());

    // Overlay métallique
    final rect = Offset.zero & size;
    final gradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.scratchOverlay,
        AppColors.scratchOverlayDark,
        Color(0xFF9BB0BE),
        AppColors.scratchOverlayDark,
      ],
      stops: [0.0, 0.35, 0.7, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));

    // Motif grain / foil
    final foil = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var i = 0; i < size.width; i += 7) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i.toDouble(), size.height), foil);
    }
    for (var j = 0; j < size.height; j += 9) {
      canvas.drawLine(
        Offset(0, j.toDouble()),
        Offset(size.width, j.toDouble()),
        Paint()..color = Colors.black.withValues(alpha: 0.05),
      );
    }

    // Texte "GRATTEZ ICI"
    final tp = TextPainter(
      text: TextSpan(
        text: 'GRATTEZ ICI',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.55),
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: 3,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
    );

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, clearPaint);
      // points isolés
      if (stroke.length == 1) {
        canvas.drawCircle(
          stroke.first,
          brushRadius,
          Paint()..blendMode = BlendMode.clear,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ScratchPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.brushRadius != brushRadius;
  }
}

class _DefaultScratchCover extends StatelessWidget {
  const _DefaultScratchCover();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.expand();
  }
}

/// Contenu révélé sous la couche à gratter.
class ScratchRevealContent extends StatelessWidget {
  const ScratchRevealContent({
    super.key,
    required this.isWinner,
    this.rewardTitle,
    this.rewardSubtitle,
    this.isLoading = false,
  });

  final bool isWinner;
  final String? rewardTitle;
  final String? rewardSubtitle;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isWinner
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2A2108),
                  Color(0xFF1A3748),
                  Color(0xFF163028),
                ],
              )
            : AppColors.gradientTicket,
      ),
      child: Center(
        child: isLoading
            ? const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.gold),
                  SizedBox(height: 16),
                  Text(
                    'Tirage sécurisé…',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              )
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isWinner
                          ? Icons.emoji_events_rounded
                          : Icons.sentiment_neutral_rounded,
                      size: 56,
                      color: isWinner ? AppColors.gold : AppColors.textMuted,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isWinner ? 'Vous avez gagné !' : 'Pas de gain',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: isWinner
                                ? AppColors.goldSoft
                                : AppColors.textSecondary,
                          ),
                    ),
                    if (rewardTitle != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        rewardTitle!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                    if (rewardSubtitle != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        rewardSubtitle!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
