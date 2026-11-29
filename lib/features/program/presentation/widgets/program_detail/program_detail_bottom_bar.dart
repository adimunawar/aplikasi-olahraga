import 'package:material_ui/material_ui.dart';

import '../../../../../core/widgets/app_button.dart';

class ProgramDetailBottomBar extends StatelessWidget {
  final bool isCurrentActive;
  final bool isLoading;
  final VoidCallback onStartProgram;

  const ProgramDetailBottomBar({
    super.key,
    required this.isCurrentActive,
    required this.isLoading,
    required this.onStartProgram,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(top: BorderSide(color: colorScheme.outline, width: 1)),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  offset: const Offset(0, -4),
                  blurRadius: 12,
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: AppButton.primary(
          text: isCurrentActive ? 'Program Sedang Aktif' : 'Start Program',
          icon: isCurrentActive
              ? Icons.check_circle_rounded
              : Icons.play_arrow_rounded,
          isLoading: isLoading,
          onPressed: isCurrentActive ? null : onStartProgram,
        ),
      ),
    );
  }
}
