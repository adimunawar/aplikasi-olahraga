import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_router.dart';
import '../../domain/models/program_day.dart';
import '../../domain/models/workout_program.dart';
import '../controllers/program_detail_controller.dart';
import '../controllers/program_detail_state.dart';
import '../widgets/program_detail/program_detail_widgets.dart';

/// Program detail screen displaying hero banner, metrics, Overview/Schedule tabs, and Start CTA.
class ProgramDetailScreen extends ConsumerStatefulWidget {
  final String programId;

  const ProgramDetailScreen({super.key, required this.programId});

  @override
  ConsumerState<ProgramDetailScreen> createState() =>
      _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends ConsumerState<ProgramDetailScreen> {
  int _selectedTabIndex = 0;
  bool _isBookmarked = false;

  void _handleDayTap(ProgramDay day, WorkoutProgram program) {
    if (day.isRest) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Today is an active rest & recovery day.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    context.push(
      AppRoutes.workoutDetail,
      extra: WorkoutDetailArgs(
        dayNumber: day.day,
        weekDayText: 'Week ${day.week} • Day ${day.day}',
        workoutTitle: day.title ?? 'Workout Session',
        targetMusclesText: day.focus,
        durationText: '${day.estimatedDurationMinutes} min',
        levelText: program.difficulty.label,
      ),
    );
  }

  Future<void> _handleStartProgram(
    ProgramDetailController controller,
    ProgramDetailState state,
  ) async {
    final program = state.program;
    if (program == null) return;

    if (state.hasPendingWorkoutSession) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Switch Active Program?'),
          content: const Text(
            'You have an active workout session in progress. Switching programs will close that session while keeping your completed workout history.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Switch Program'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final success = await controller.startProgram();
    if (!mounted || !success) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Program "${program.title.en}" activated!'),
        duration: const Duration(seconds: 2),
      ),
    );
    context.go(AppRoutes.plans);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(programDetailControllerProvider(widget.programId));
    final controller = ref.read(
      programDetailControllerProvider(widget.programId).notifier,
    );
    final program = state.program;

    if (state.isLoading && program == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (program == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Program Detail')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.errorMessage ?? 'Unable to load program details.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: controller.loadProgram,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProgramDetailHero(
                    program: program,
                    isBookmarked: _isBookmarked,
                    onBack: () => context.pop(),
                    onToggleBookmark: () {
                      setState(() => _isBookmarked = !_isBookmarked);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _isBookmarked
                                ? 'Saved to bookmarks.'
                                : 'Removed from bookmarks.',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProgramDetailMetricsRow(program: program),
                        const SizedBox(height: 16),
                        ProgramDetailTabSwitcher(
                          selectedIndex: _selectedTabIndex,
                          totalWeeks: program.totalWeeks,
                          onTabSelected: (index) =>
                              setState(() => _selectedTabIndex = index),
                        ),
                        const SizedBox(height: 16),
                        if (_selectedTabIndex == 0)
                          ProgramDetailOverviewTab(program: program)
                        else
                          ProgramDetailScheduleTab(
                            program: program,
                            selectedWeek: state.selectedWeek,
                            onSelectWeek: controller.selectWeek,
                            onDayTap: (day) => _handleDayTap(day, program),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!state.isCurrentActive)
            ProgramDetailBottomBar(
              isCurrentActive: state.isCurrentActive,
              isLoading: state.isStartingProgram,
              onStartProgram: () => _handleStartProgram(controller, state),
            ),
        ],
      ),
    );
  }
}
