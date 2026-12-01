import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:workout_app/core/router/app_router.dart';
import 'package:workout_app/core/widgets/app_snack_bar.dart';
import 'package:workout_app/features/exercises/domain/extensions/localized_string_extension.dart';
import 'package:workout_app/features/exercises/domain/models/exercise.dart';
import 'package:workout_app/features/program/domain/models/program_day.dart';
import 'package:workout_app/features/workout_session/domain/models/exercise_prescription.dart';
import 'package:workout_app/features/workout_session/domain/services/workout_prescription_resolver.dart';
import 'package:workout_app/i18n/strings.g.dart';

import '../controllers/workout_session_controller.dart';
import '../controllers/workout_session_state.dart';
import '../widgets/workout_session_widgets.dart';
import 'rest_timer_screen.dart';

/// Layar Active Workout (Mockup 1:1 Resolusi Tinggi):
/// - Presentation Layer murni (ConsumerStatefulWidget) dengan Riverpod 2.x
/// - Terhubung ke WorkoutSessionController untuk sinkronisasi SQLite lokal & Supabase Cloud
/// - Komposisi UI dipecah ke widgets/ (overlay, selebrasi, opsi, dialog konflik)
class WorkoutSessionScreen extends ConsumerStatefulWidget {
  final ProgramDay day;
  final List<Exercise> exercises;
  final String? programId;

  /// Tanggal jadwal sesi (bukan selalu hari ini).
  final DateTime? scheduledDate;

  /// Sesi in_progress yang harus dilanjutkan.
  final String? activeSessionId;

  /// Preskripsi per exerciseId (target set, reps, rest).
  final Map<String, WorkoutExercisePrescription> prescriptions;

  const WorkoutSessionScreen({
    super.key,
    required this.day,
    required this.exercises,
    this.programId,
    this.scheduledDate,
    this.activeSessionId,
    this.prescriptions = const {},
  });

  @override
  ConsumerState<WorkoutSessionScreen> createState() =>
      _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends ConsumerState<WorkoutSessionScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  int _currentSetValue = 0;
  bool _pendingFinishIsEndingEarly = false;
  bool _isFinishingSession = false;

  @override
  void initState() {
    super.initState();
    if (widget.exercises.isEmpty) return;

    // Persist waktu aktif saat aplikasi berpindah ke background/tertutup.
    WidgetsBinding.instance.addObserver(this);
    // Jaga layar tetap menyala saat latihan berlangsung
    WakelockPlus.enable();
    // Timer & kontrol workout hanya aktif SETELAH persiapan sesi selesai.
    // Menjalankan di postFrameCallback memastikan build() sudah memanggil
    // ref.watch sehingga controller autoDispose tidak di-dispose prematur,
    // serta context navigator siap untuk menampilkan dialog jika ada konflik.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _prepareSession();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      // Simpan akumulasi waktu aktif sebelum sesi "hilang" dari latar depan.
      ref.read(workoutSessionControllerProvider.notifier).persistElapsedNow();
    }
  }

  @override
  void dispose() {
    if (widget.exercises.isNotEmpty) {
      WidgetsBinding.instance.removeObserver(this);
      _timer?.cancel();
      WakelockPlus.disable();
    }
    super.dispose();
  }

  /// Resolver preskripsi per exercise (pure logic, bisa di-subclass di test).
  WorkoutPrescriptionResolver get _resolver => WorkoutPrescriptionResolver(
    day: widget.day,
    exercises: widget.exercises,
    explicitPrescriptions: widget.prescriptions,
  );

  /// Nama exercise sesuai bahasa aktif, dengan fallback bila terjemahan kosong.
  String _exerciseName(Exercise exercise) =>
      exercise.name.localized(LocaleSettings.currentLocale.languageCode);

  String get _programTitle {
    if (widget.day.focus.isNotEmpty) return widget.day.focus;

    final typeTitle = widget.day.type.localizedTitle(
      LocaleSettings.currentLocale.languageCode,
    );
    if (typeTitle.isNotEmpty) return typeTitle;

    return t.workoutSession.defaultProgramTitle;
  }

  int get _totalExercises => widget.exercises.length;

  Exercise _getCurrentExercise(int currentIndex) {
    if (widget.exercises.isEmpty) {
      throw StateError('Cannot get exercise from an empty exercise list.');
    }
    final clampedIndex = currentIndex.clamp(0, widget.exercises.length - 1);
    return widget.exercises[clampedIndex];
  }

  /// Membuat record in_progress atau memulihkan sesi yang sudah berjalan,
  /// sehingga user tidak mengulang latihan dari awal setelah aplikasi tertutup.
  Future<void> _prepareSession() async {
    if (widget.exercises.isEmpty) return;
    try {
      final notifier = ref.read(workoutSessionControllerProvider.notifier);

      final result = await notifier.prepareSession(
        programId: widget.programId ?? 'upper_body_strength',
        dayNumber: widget.day.day,
        programTitle: _programTitle,
        scheduledDate: widget.scheduledDate ?? DateTime.now(),
        exerciseIds: widget.exercises.map((exercise) => exercise.id).toList(),
        prescriptions: _resolver.buildAll(),
        resumeSessionId: widget.activeSessionId,
      );

      if (!mounted) return;

      switch (result) {
        case SessionPrepared():
          _startTimer();
        case SessionConflict():
          await _handleConflictingSession(result);
        case SessionPreparationFailed():
          break; // State sudah berisi error; UI menampilkan tombol retry.
      }
    } catch (e, stack) {
      debugPrint('[WorkoutSessionScreen] Error in _prepareSession: $e\n$stack');
    }
  }

  /// Ada sesi in_progress lain (program/jadwal berbeda). Sesi lama TIDAK
  /// otomatis di-abandon: user memilih melanjutkan atau mengakhirinya.
  Future<void> _handleConflictingSession(SessionConflict conflict) async {
    final choice = await ConflictSessionDialog.show(
      context,
      programTitle: conflict.existingProgramTitle,
      dayNumber: conflict.existingDayNumber,
    );

    if (!mounted) return;
    final notifier = ref.read(workoutSessionControllerProvider.notifier);

    if (choice == 'resume') {
      // Ganti layar ini dengan detail sesi LAMA: tombolnya jadi "Lanjutkan
      // Latihan" (activeSessionId) sehingga sesi lama benar-benar dilanjutkan,
      // bukan sekadar menutup layar.
      context.pushReplacement(
        AppRoutes.workoutDetail,
        extra: WorkoutDetailArgs(
          dayNumber: conflict.existingDayNumber,
          programId: conflict.existingProgramId,
          weekDayText: 'Hari ${conflict.existingDayNumber}',
          workoutTitle: conflict.existingProgramTitle,
          targetMusclesText: conflict.existingProgramTitle,
          scheduledDate: conflict.existingScheduledDate,
          activeSessionId: conflict.existingSessionId,
        ),
      );
      return;
    }

    if (choice == 'discard') {
      final result = await notifier.discardConflictingAndStart(
        conflictingSessionId: conflict.existingSessionId,
        programId: widget.programId ?? 'upper_body_strength',
        dayNumber: widget.day.day,
        programTitle: _programTitle,
        scheduledDate: widget.scheduledDate ?? DateTime.now(),
        exerciseIds: widget.exercises.map((exercise) => exercise.id).toList(),
        prescriptions: _resolver.buildAll(),
      );
      if (!mounted) return;
      if (result is SessionPrepared) {
        _startTimer();
      }
      return;
    }

    // Jika user menutup dialog tanpa memilih opsi (misal back button Android),
    // kembali ke halaman sebelumnya agar tidak stuck di loading overlay.
    context.pop();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      // Menghitung durasi sesi; countdown hanya berjalan pada fase Rest.
      ref
          .read(workoutSessionControllerProvider.notifier)
          .tickTimer(totalExercises: _totalExercises);
    });
  }

  Future<void> _onNextPressed(int actualValue) async {
    final t = Translations.of(context);
    final controller = ref.read(workoutSessionControllerProvider.notifier);
    final currentState = ref.read(workoutSessionControllerProvider);
    if (_isFinishingSession || currentState.isSaving) return;
    controller.clearError();
    if (!currentState.isSessionReady) return;

    final currentExercise = _getCurrentExercise(
      currentState.currentExerciseIndex,
    );
    final prescription = _resolver.forExercise(currentExercise.id);
    final isDuration =
        currentExercise.trackingType == TrackingType.duration ||
        prescription.isDuration;

    // Tampilkan RIR sheet agar user bisa input RIR & form score secara manual
    await SetCompletionRirSheet.show(
      context: context,
      setNumber: currentState.currentSet,
      totalSets: currentState.totalSetsPerExercise,
      exerciseName: _exerciseName(currentExercise),
      targetReps: prescription.maxReps,
      isDuration: isDuration,
      targetDurationSeconds: prescription.targetDurationSeconds,
      initialValue: actualValue,
      restSeconds: currentState.restDurationSeconds ~/ 1000,
      onConfirm:
          ({
            actualReps,
            durationSeconds,
            required rir,
            required formScore,
          }) async {
            if (!mounted) return;
            final outcome = await controller.completeSetAndAdvance(
              exerciseId: currentExercise.id,
              setNumber: currentState.currentSet,
              actualReps: actualReps ?? (isDuration ? null : actualValue),
              targetReps: prescription.maxReps,
              durationSeconds:
                  durationSeconds ?? (isDuration ? actualValue : null),
              rir: rir,
              formScore: formScore,
              totalExercises: _totalExercises,
            );
            if (!mounted) return;

            switch (outcome) {
              case SetCompletionOutcome.saveFailed:
                AppSnackBar.showError(context, t.workoutSession.saveSetFailed);
              case SetCompletionOutcome.workoutFinished:
                _timer?.cancel();
                _openSummaryScreen();
              case SetCompletionOutcome.restStarted:
                break;
            }
          },
    );
  }

  Future<void> _openSummaryScreen({bool isEndingEarly = false}) async {
    final sessionState = ref.read(workoutSessionControllerProvider);
    final controller = ref.read(workoutSessionControllerProvider.notifier);
    if (sessionState.isSaving ||
        sessionState.completedResult != null ||
        !sessionState.isSessionReady ||
        controller.sessionId == null ||
        _isFinishingSession) {
      return;
    }

    setState(() => _isFinishingSession = true);
    _pendingFinishIsEndingEarly = isEndingEarly;
    _timer?.cancel();

    try {
      // Snapshot from the already-restored in-memory set log. Never query the
      // repository after completion, when the active session is already closed.
      final completedExercisesCount = controller.completedExerciseCount;
      final programTitle = _programTitle;

      // Complete the workout before attempting any optional profile read.
      final result = await controller.finishWorkoutSession(
        programId: widget.programId ?? 'upper_body_strength',
        dayNumber: widget.day.day,
        programTitle: programTitle,
        totalExercises: _totalExercises,
        isEndingEarly: isEndingEarly,
      );

      if (!mounted) return;
      if (result == null) {
        // Finalization failed and the session is still active. Resume elapsed
        // time while the user decides to retry or leave the workout.
        _startTimer();
        return;
      }

      // Profile is presentation-only. Bound the optional local/cloud lookup
      // so it cannot hold the user on a completed workout indefinitely.
      final userName = await controller.loadSummaryUserName();
      if (!mounted) return;

      final exercisesCount = isEndingEarly
          ? completedExercisesCount
          : _totalExercises;

      context.go(
        AppRoutes.workoutCompleted,
        extra: WorkoutCompletedArgs(
          userName: userName,
          workoutTitle: programTitle,
          focusText: _programTitle,
          durationMinutes: result.durationMinutes,
          exercisesCount: exercisesCount,
          caloriesBurned: result.caloriesBurned,
          result: result,
          weekDayText: 'Week ${widget.day.week} • Day ${widget.day.day}',
          setsCountText: '${result.completedSets}',
          progressionDecisions: result.progressionDecisions,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isFinishingSession = false);
      }
    }
  }

  void _showOptionsSheet() {
    final sessionState = ref.read(workoutSessionControllerProvider);
    final notifier = ref.read(workoutSessionControllerProvider.notifier);
    if (_isFinishingSession ||
        sessionState.isSaving ||
        sessionState.completedResult != null ||
        !sessionState.isSessionReady ||
        notifier.sessionId == null) {
      return;
    }
    WorkoutOptionsSheet.show(
      context,
      onRestartRestTimer: notifier.resetCurrentSetTimer,
      onFinishNow: () => _openSummaryScreen(isEndingEarly: true),
      onExit: () async {
        final currentState = ref.read(workoutSessionControllerProvider);
        if (_isFinishingSession ||
            currentState.isSaving ||
            currentState.completedResult != null) {
          return;
        }
        await notifier.abandonActiveSession();
        if (mounted) context.pop();
      },
    );
  }

  void _skipRest() {
    ref.read(workoutSessionControllerProvider.notifier).skipRest();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.exercises.isEmpty) {
      return WorkoutSessionEmptyState(programTitle: _programTitle);
    }

    final sessionState = ref.watch(workoutSessionControllerProvider);
    final isFinishingSession = sessionState.isSaving || _isFinishingSession;
    final sessionController = ref.read(
      workoutSessionControllerProvider.notifier,
    );
    final canShowOptions =
        sessionState.isSessionReady &&
        sessionController.sessionId != null &&
        !isFinishingSession;
    final canCompleteSet = sessionState.isSessionReady && !isFinishingSession;
    final exercise = _getCurrentExercise(sessionState.currentExerciseIndex);
    final prescription = _resolver.forExercise(exercise.id);
    final isDuration =
        exercise.trackingType == TrackingType.duration ||
        prescription.isDuration;
    final targetValue = isDuration
        ? (prescription.targetDurationSeconds ?? 45)
        : prescription.maxReps;

    if (sessionState.phase == WorkoutSessionPhase.resting) {
      return PopScope<Object?>(
        canPop: !isFinishingSession,
        child: RestTimerScreen(
          nextExerciseName: _exerciseName(exercise),
          nextSet: sessionState.currentSet,
          totalSets: sessionState.totalSetsPerExercise,
          remainingSeconds: sessionState.remainingRestSeconds,
          totalSeconds: sessionState.restDurationSeconds,
          isPaused: sessionState.isTimerPaused,
          // Back arrow KELUAR dari layar sesi (sesi tetap in_progress dan bisa
          // dilanjutkan), bukan skip rest — itu tugas tombol Skip Rest.
          onExitSession: () {
            if (!isFinishingSession) context.pop();
          },
          onAdjustTime: ref
              .read(workoutSessionControllerProvider.notifier)
              .adjustRestSeconds,
          onPauseToggle: ref
              .read(workoutSessionControllerProvider.notifier)
              .togglePauseTimer,
          onSkipRest: _skipRest,
        ),
      );
    }

    return PopScope<Object?>(
      canPop: !isFinishingSession,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: WorkoutSessionAppBar(
          currentExerciseIndex: sessionState.currentExerciseIndex,
          totalExercises: _totalExercises,
          isFinishingSession: isFinishingSession,
          canShowOptions: canShowOptions,
          onBackPressed: () => context.pop(),
          onOptionsPressed: _showOptionsSheet,
        ),
        body: Stack(
          children: [
            ActiveWorkoutContent(
              sessionState: sessionState,
              exercise: exercise,
              prescription: prescription,
              totalExercises: _totalExercises,
              onRepCounterChanged: (value) => _currentSetValue = value,
              onFullscreen: () {
                if (!isFinishingSession) {
                  context.push(AppRoutes.exerciseDetail, extra: exercise);
                }
              },
            ),

            // Overlay persiapan / error / simpan (menutup kontrol sampai siap).
            if (sessionState.isPreparing)
              WorkoutSessionOverlay(
                phase: WorkoutSessionOverlayPhase.preparing,
                errorMessage: '',
                onRetry: _prepareSession,
              )
            else if (sessionState.errorMessage != null &&
                sessionState.completedResult == null)
              WorkoutSessionOverlay(
                phase: WorkoutSessionOverlayPhase.error,
                errorMessage: sessionState.errorMessage!,
                onRetry: _prepareSession,
              )
            else if (isFinishingSession)
              WorkoutSessionOverlay(
                phase: WorkoutSessionOverlayPhase.saving,
                errorMessage: '',
                onRetry: _prepareSession,
              ),
          ],
        ),
        bottomNavigationBar: WorkoutSessionBottomBar(
          hasCompletionError: sessionState.completionError != null,
          isFinishingSession: isFinishingSession,
          canCompleteSet: canCompleteSet,
          onCompleteSet: () => _onNextPressed(
            _currentSetValue == 0 ? targetValue : _currentSetValue,
          ),
          onRetryFinish: () =>
              _openSummaryScreen(isEndingEarly: _pendingFinishIsEndingEarly),
        ),
      ),
    );
  }
}
