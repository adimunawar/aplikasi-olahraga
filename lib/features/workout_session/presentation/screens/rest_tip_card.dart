// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../../core/theme/app_typography.dart';
import '../../../../i18n/strings.g.dart';

/// Kartu tips istirahat — tampil di bagian bawah rest screen.
class RestTipCard extends StatelessWidget {
  const RestTipCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final theme = Theme.of(context);
    final surfaceColor = theme.brightness == Brightness.dark
        ? const Color(0xFF282E38)
        : const Color(0xFFF3FBE5);
    final borderColor = theme.brightness == Brightness.dark
        ? const Color(0xFF363D4A)
        : const Color(0xFFE4F3C5);
    final iconColor = theme.brightness == Brightness.dark
        ? Colors.greenAccent
        : const Color(0xFF6AA01E);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.workoutSession.restTipTitle,
                  style: AppTypography.labelLarge.copyWith(
                    color: iconColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.workoutSession.restTipDescription,
                  style: AppTypography.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
