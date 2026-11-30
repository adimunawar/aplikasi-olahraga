import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_smart_image.dart';
import '../../../domain/models/workout_program.dart';

class ProgramDetailHero extends StatelessWidget {
  final WorkoutProgram program;
  final bool isBookmarked;
  final VoidCallback onBack;
  final VoidCallback onToggleBookmark;

  const ProgramDetailHero({
    super.key,
    required this.program,
    required this.isBookmarked,
    required this.onBack,
    required this.onToggleBookmark,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final topPadding = MediaQuery.paddingOf(context).top;
    final fallbackAsset =
        program.coachPoseAsset ?? 'assets/images/coach_hero.png';
    final primaryAsset = program.bannerAsset.isNotEmpty
        ? program.bannerAsset
        : fallbackAsset;

    return SizedBox(
      height: 228 + topPadding,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          primaryAsset.startsWith('http')
              ? AppSmartImage(imagePathOrUrl: primaryAsset, fit: BoxFit.cover)
              : Image.asset(
                  primaryAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => AppSmartImage(
                    imagePathOrUrl: fallbackAsset,
                    fit: BoxFit.cover,
                  ),
                ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.15),
                  Colors.black.withValues(alpha: 0.85),
                ],
              ),
            ),
          ),
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CircleOverlayButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: onBack,
                ),
                _CircleOverlayButton(
                  icon: isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  onTap: onToggleBookmark,
                ),
              ],
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    program.category.label,
                    style: AppTypography.labelSmall.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  program.title.en,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.displayMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 24,
                    height: 1.15,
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

class _CircleOverlayButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleOverlayButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.48),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}
