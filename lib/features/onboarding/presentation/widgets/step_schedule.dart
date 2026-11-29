import 'package:material_ui/material_ui.dart';

import '../../../../i18n/strings.g.dart';
import 'onboarding_step_header.dart';
import 'step_schedule/step_schedule_widgets.dart';

/// Step 6 of 8: How often can you work out? (Light & Dark Mode)
class StepSchedule extends StatelessWidget {
  final int daysPerWeek;
  final int durationMin;
  final ValueChanged<int> onDaysPerWeekChanged;
  final ValueChanged<int> onDurationMinChanged;

  const StepSchedule({
    super.key,
    required this.daysPerWeek,
    required this.durationMin,
    required this.onDaysPerWeekChanged,
    required this.onDurationMinChanged,
  });

  static const List<int> _frequencies = [2, 3, 4, 5, 6];
  static const List<int> _durations = [30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context).onboarding.schedule;
    final weeklyMinutes = daysPerWeek * durationMin;
    final formattedWeeklyMinutes = t
        .minutes(n: weeklyMinutes)
        .replaceFirst('$weeklyMinutes', '±$weeklyMinutes');

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingStepHeader(title: t.title, subtitle: t.subtitle),
          const SizedBox(height: 28),
          ScheduleSectionHeader(
            icon: Icons.calendar_today_rounded,
            title: t.frequencyTitle,
            subtitle: t.frequencySubtitle,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _frequencies.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: ScheduleFrequencyChip(
                    topLabel: t
                        .daysPerWeek(n: _frequencies[i])
                        .split(' / ')
                        .first,
                    bottomLabel:
                        '/${t.daysPerWeek(n: _frequencies[i]).split(' / ').last}',
                    isSelected: daysPerWeek == _frequencies[i],
                    onTap: () => onDaysPerWeekChanged(_frequencies[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),
          ScheduleSectionHeader(
            icon: Icons.timer_outlined,
            title: t.sessionDuration,
            subtitle: t.durationSubtitle,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < _durations.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: ScheduleDurationChip(
                    label: t.minutes(n: _durations[i]),
                    isSelected: durationMin == _durations[i],
                    onTap: () => onDurationMinChanged(_durations[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 28),
          ScheduleSummaryBanner(
            title: t.weeklyEstimate,
            highlightValue: formattedWeeklyMinutes,
            detailText: '($daysPerWeek × ${t.minutes(n: durationMin)})',
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
