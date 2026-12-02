import 'package:material_ui/material_ui.dart';

import 'rest_tip_card.dart';

/// Bar berisi tombol kontrol istirahat: -10s, pause/play, +10s, dan skip.
class RestControlsBar extends StatelessWidget {
  final VoidCallback onMinusTen;
  final VoidCallback onPauseToggle;
  final VoidCallback onPlusTen;
  final VoidCallback onSkipRest;
  final String minusTenLabel;
  final String plusTenLabel;
  final String skipLabel;
  final bool isPaused;

  const RestControlsBar({
    super.key,
    required this.onMinusTen,
    required this.onPauseToggle,
    required this.onPlusTen,
    required this.onSkipRest,
    required this.minusTenLabel,
    required this.plusTenLabel,
    required this.skipLabel,
    required this.isPaused,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _ControlButton(
              label: minusTenLabel,
              onTap: onMinusTen,
              theme: theme,
            ),
            _PauseButton(
              isPaused: isPaused,
              onTap: onPauseToggle,
              theme: theme,
            ),
            _ControlButton(label: plusTenLabel, onTap: onPlusTen, theme: theme),
          ],
        ),
        const SizedBox(height: 24),
        const RestTipCard(),
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: onSkipRest,
          icon: Icon(
            Icons.skip_next_rounded,
            color: theme.colorScheme.onSurface,
            size: 19,
          ),
          label: Text(
            skipLabel,
            style: textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final ThemeData theme;

  const _ControlButton({
    required this.label,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: 70,
          height: 46,
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseButton extends StatelessWidget {
  final bool isPaused;
  final VoidCallback onTap;
  final ThemeData theme;

  const _PauseButton({
    required this.isPaused,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.colorScheme.surface,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 58,
          height: 58,
          child: Icon(
            isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            color: theme.colorScheme.onSurface,
            size: 27,
          ),
        ),
      ),
    );
  }
}
