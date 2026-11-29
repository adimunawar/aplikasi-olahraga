import 'package:material_ui/material_ui.dart';

class ScheduleSelectedBadge extends StatelessWidget {
  final ColorScheme colorScheme;

  const ScheduleSelectedBadge({super.key, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: colorScheme.onPrimary,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.check_rounded, size: 12, color: colorScheme.primary),
    );
  }
}
