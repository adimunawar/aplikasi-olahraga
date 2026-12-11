import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../i18n/strings.g.dart';
import '../../../exercises/data/datasources/exercise_local_datasource.dart';
import '../../../exercises/data/repositories/exercise_repository_impl.dart';
import '../../../program/domain/services/dynamic_program_generator.dart';
import '../../../program/presentation/controllers/draft_program_provider.dart';

/// Alasan spesifik kegagalan pembuatan program.
enum _PlanFailure {
  /// Katalog latihan kosong (Supabase gagal/offline dan fallback lokal juga kosong).
  catalogEmpty,

  /// Katalog ada, tetapi latihan yang dibutuhkan blueprint tidak ditemukan.
  missingExercise,

  /// Kegagalan lain di pipeline generator.
  generationFailed,
}

/// Menerjemahkan error generator menjadi alasan yang bisa ditampilkan.
///
/// Generator melempar `StateError` dengan pesan
/// ``Required exercise "<id>" is missing from the exercise catalog.`` ketika
/// blueprint membutuhkan latihan yang tidak ada.
({_PlanFailure reason, String? exerciseId}) _classifyPlanFailure(Object error) {
  final message = error is StateError ? error.message : error.toString();

  if (message.contains('catalog is empty')) {
    return (reason: _PlanFailure.catalogEmpty, exerciseId: null);
  }

  final missing = RegExp(r'Required exercise "([^"]+)" is missing')
      .firstMatch(message);
  if (missing != null) {
    return (reason: _PlanFailure.missingExercise, exerciseId: missing.group(1));
  }

  return (reason: _PlanFailure.generationFailed, exerciseId: null);
}

/// Screen Proses Nyata Pembuatan Program (Prioritas P0 & Mockup Baris 2, Layar 1):
/// "Creating your personal plan..."
/// Menjalankan komputasi aktual generator berdasarkan input profil pengguna nyata,
/// memperbarui status checklist langkah demi langkah, dan menyimpan hasil sebagai Draft
/// TANPA mengaktifkan atau menyimpannya ke database sebelum disetujui pengguna.
class CreatingPlanScreen extends ConsumerStatefulWidget {
  const CreatingPlanScreen({super.key});

  @override
  ConsumerState<CreatingPlanScreen> createState() => _CreatingPlanScreenState();
}

class _CreatingPlanScreenState extends ConsumerState<CreatingPlanScreen> {
  int _activeStepIndex = 0;
  bool _isCancelled = false;
  _PlanFailure? _failure;
  String? _failureExerciseId;
  String? _failureDetail;

  @override
  void initState() {
    super.initState();
    _runGenerationPipeline();
  }

  @override
  void dispose() {
    _isCancelled = true;
    super.dispose();
  }

  Future<void> _runGenerationPipeline() async {
    try {
      final db = AppDatabase.instance;

      // Step 1: Read the actual onboarding profile and exercise catalog.
      if (!mounted || _isCancelled) return;
      setState(() => _activeStepIndex = 0);
      await WidgetsBinding.instance.endOfFrame;

      var profile = ref.read(onboardingProfileProvider);
      profile ??= await db.getUserProfile();

      final exerciseRepo = ExerciseRepositoryImpl(
        ExerciseLocalDatasource(db: db),
      );
      final catalog = await exerciseRepo.getExercises();
      if (catalog.isEmpty) {
        throw StateError(
          'Cannot generate a workout plan because the exercise catalog is empty.',
        );
      }

      // Step 2: Resolve the initial movement variation from the user's level.
      if (!mounted || _isCancelled) return;
      setState(() => _activeStepIndex = 1);
      await WidgetsBinding.instance.endOfFrame;

      final startingPushId = profile.experienceLevel == 'advanced'
          ? 'diamond_push_up'
          : (profile.experienceLevel == 'intermediate'
                ? 'push_up'
                : 'knee_push_up');

      // Step 3: Run the real program generator.
      if (!mounted || _isCancelled) return;
      setState(() => _activeStepIndex = 2);
      await WidgetsBinding.instance.endOfFrame;

      final generated = const DynamicProgramGenerator().generate(
        userProfile: profile,
        catalogExercises: catalog,
        startingPushExerciseId: startingPushId,
        startDate: profile.updatedAt,
      );
      if (generated.sessions.isEmpty) {
        throw StateError(
          'No workout sessions could be generated. Please review your preferences.',
        );
      }

      // Step 4: Keep the generated result in memory as a draft only.
      if (!mounted || _isCancelled) return;
      setState(() => _activeStepIndex = 3);
      await WidgetsBinding.instance.endOfFrame;

      ref.read(draftProgramProvider.notifier).state = generated;

      if (!mounted || _isCancelled) return;
      setState(() => _activeStepIndex = 4);
      await WidgetsBinding.instance.endOfFrame;

      if (mounted && !_isCancelled) {
        context.pushReplacement(AppRoutes.planReady);
      }
    } catch (e) {
      debugPrint('[CreatingPlanScreen] Error in real generation pipeline: $e');
      ref.read(draftProgramProvider.notifier).state = null;
      final classified = _classifyPlanFailure(e);
      if (mounted && !_isCancelled) {
        setState(() {
          _failure = classified.reason;
          _failureExerciseId = classified.exerciseId;
          _failureDetail = _describeForDiagnostics(e);
        });
      }
    }
  }

  /// Detail teknis singkat untuk tim; tetap tampil agar developer tahu
  /// ini masalah data atau bug.
  String _describeForDiagnostics(Object error) {
    if (error is StateError) return error.message;
    final text = error.toString();
    return text.length > 160 ? '${text.substring(0, 160)}â€¦' : text;
  }

  String _failureMessage(BuildContext context) {
    final errors = Translations.of(context).onboarding.creating.errors;
    return switch (_failure) {
      _PlanFailure.catalogEmpty => errors.catalogEmpty,
      _PlanFailure.missingExercise => errors.missingExercise(
        id: _failureExerciseId ?? '?',
      ),
      _PlanFailure.generationFailed => errors.generationFailed(
        detail: _failureDetail ?? 'unknown',
      ),
      null => '',
    };
  }

  Future<void> _retryGeneration() async {
    if (!mounted) return;
    _isCancelled = false;
    ref.read(draftProgramProvider.notifier).state = null;
    setState(() {
      _activeStepIndex = 0;
      _failure = null;
      _failureExerciseId = null;
      _failureDetail = null;
    });
    await _runGenerationPipeline();
  }

  Widget _buildErrorState(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: colorScheme.error.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: colorScheme.error,
                  size: 38,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'We couldn’t create your plan',
                textAlign: TextAlign.center,
                style: AppTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _failureMessage(context),
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _retryGeneration,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => context.go(AppRoutes.onboarding),
                child: const Text('Review my preferences'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context).onboarding.creating;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    if (_failure != null) {
      return _buildErrorState(context);
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),

              // Ilustrasi Dokumen & Dumbbell Lime
              Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.25),
                        blurRadius: 28,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.fitness_center_rounded,
                      size: 56,
                      color: isDark
                          ? colorScheme.primary
                          : AppColors.greenBrand,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 38),

              // Judul & Subtitle
              Center(
                child: Text(
                  t.title,
                  textAlign: TextAlign.center,
                  style: AppTypography.displayMedium.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                    height: 1.2,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  t.subtitle,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 36),

              // Checklist Animasi Proses Nyata 4 Langkah
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: colorScheme.outline, width: 1.2),
                  boxShadow: isDark ? null : AppColors.cardShadow,
                ),
                child: Column(
                  children: List.generate(t.steps.length, (index) {
                    final isChecked = index < _activeStepIndex;
                    final isCurrent = index == _activeStepIndex;
                    final accentColor = isDark
                        ? colorScheme.primary
                        : AppColors.greenBrand;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isChecked
                                  ? accentColor
                                  : (isCurrent
                                        ? colorScheme.primaryContainer
                                        : colorScheme.surfaceContainerHighest),
                              border: Border.all(
                                color: isChecked || isCurrent
                                    ? accentColor
                                    : colorScheme.outline,
                                width: 1.5,
                              ),
                            ),
                            child: isChecked
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: colorScheme.onPrimary,
                                  )
                                : (isCurrent
                                      ? Center(
                                          child: SizedBox(
                                            width: 12,
                                            height: 12,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: accentColor,
                                            ),
                                          ),
                                        )
                                      : null),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            t.steps[index],
                            style: AppTypography.labelMedium.copyWith(
                              fontWeight: isChecked || isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 13.5,
                              color: isChecked || isCurrent
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
