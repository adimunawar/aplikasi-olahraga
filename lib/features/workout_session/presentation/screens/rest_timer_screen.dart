import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../i18n/strings.g.dart';
import 'rest_controls_bar.dart';

/// Dedicated rest phase shown between completed sets.
class RestTimerScreen extends StatelessWidget {
  final String nextExerciseName;
  final int nextSet;
  final int totalSets;
  final int remainingSeconds;
  final int totalSeconds;
  final bool isPaused;

  /// Keluar dari layar sesi (sesi tetap in_progress & bisa dilanjutkan).
  final VoidCallback onExitSession;
  final ValueChanged<int> onAdjustTime;
  final VoidCallback onPauseToggle;
  final VoidCallback onSkipRest;

  const RestTimerScreen({
    super.key,
    required this.nextExerciseName,
    required this.nextSet,
    required this.totalSets,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.isPaused,
    required this.onExitSession,
    required this.onAdjustTime,
    required this.onPauseToggle,
    required this.onSkipRest,
  });

  String _formatTime(int seconds) {
    final safeSeconds = seconds.clamp(0, 5999).toInt();
    final minutes = (safeSeconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (safeSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final theme = Theme.of(context);
    final progress = totalSeconds > 0
        ? (remainingSeconds / totalSeconds).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: onExitSession,
          icon: Icon(
            Icons.arrow_back_rounded,
            color: theme.colorScheme.onSurface,
          ),
        ),
        title: Text(
          t.workoutSession.restTitle,
          style: AppTypography.headlineSmall.copyWith(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ringSize = math
                .min(238.0, math.max(170.0, constraints.maxHeight * 0.4))
                .clamp(150.0, 238.0);

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
                    child: Column(
                      children: [
                        const SizedBox(height: 12),
                        // Next exercise info
                        Text(
                          t.workoutSession.restNextExercise(
                            exercise: nextExerciseName,
                          ),
                          textAlign: TextAlign.center,
                          style: AppTypography.titleMedium.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          t.workoutSession.restSetProgress(
                            current: nextSet,
                            total: totalSets,
                          ),
                          style: AppTypography.bodySmall.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        // Timer ring
                        _RestTimerRing(
                          ringSize: ringSize,
                          progress: progress,
                          formattedTime: _formatTime(remainingSeconds),
                          isPaused: isPaused,
                          restLabel: t.workoutSession.restTitle,
                          pausedLabel: t.workoutSession.restPaused,
                        ),
                        const Spacer(),
                        // Controls + tips + skip
                        RestControlsBar(
                          onMinusTen: () => onAdjustTime(-10),
                          onPauseToggle: onPauseToggle,
                          onPlusTen: () => onAdjustTime(10),
                          onSkipRest: onSkipRest,
                          minusTenLabel: t.workoutSession.restMinusTenSeconds,
                          plusTenLabel: t.workoutSession.restPlusTenSeconds,
                          skipLabel: t.workoutSession.skipRest,
                          isPaused: isPaused,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Custom circular progress ring with timer display inside.
class _RestTimerRing extends StatelessWidget {
  final double ringSize;
  final double progress;
  final String formattedTime;
  final bool isPaused;
  final String restLabel;
  final String pausedLabel;

  const _RestTimerRing({
    required this.ringSize,
    required this.progress,
    required this.formattedTime,
    required this.isPaused,
    required this.restLabel,
    required this.pausedLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: ringSize,
      height: ringSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(ringSize, ringSize),
            painter: _RestProgressPainter(progress: progress, theme: theme),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  restLabel,
                  style: AppTypography.titleMedium.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  formattedTime,
                  style: AppTypography.displayLarge.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontSize: 47,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (isPaused) ...[
                  const SizedBox(height: 5),
                  _RestPausedLabel(label: pausedLabel),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular progress painter for the rest timer ring.
class _RestProgressPainter extends CustomPainter {
  final double progress;
  final ThemeData theme;

  const _RestProgressPainter({required this.progress, required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgColor = theme.brightness == Brightness.dark
        ? const Color(0xFF282E38)
        : const Color(0xFFE8F5D8);

    final bgPaint = Paint()
      ..color = bgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final fgColor = theme.colorScheme.primary;
    final fgPaint = Paint()
      ..color = fgColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _RestProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.theme.brightness != theme.brightness ||
        oldDelegate.theme.colorScheme.primary != theme.colorScheme.primary;
  }
}

/// Label "DIJEDA" yang muncul saat timer istirahat dijeda.
class _RestPausedLabel extends StatelessWidget {
  final String label;

  const _RestPausedLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Text(
      label,
      style: AppTypography.labelSmall.copyWith(
        color: isDark ? Colors.greenAccent : const Color(0xFF6AA01E),
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    );
  }
}
