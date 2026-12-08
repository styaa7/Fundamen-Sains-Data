import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/consultation_model.dart';
import '../../../../core/models/thesis_progress_model.dart';
import '../../../../core/models/topic_model.dart';
import '../../../../core/services/ml_api_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class _ProgressCache {
  Thesis? thesis;
  TopicSubmission? latestTopic;
  CompletionTimePrediction? completionPrediction;
  OntimeRiskPrediction? ontimePrediction;
  int totalConsultations = 0;
  int daysSinceStart = 0;
}

class ProgressTimelineScreen extends ConsumerStatefulWidget {
  final String? studentId;

  const ProgressTimelineScreen({super.key, this.studentId});

  @override
  ConsumerState<ProgressTimelineScreen> createState() => _ProgressTimelineScreenState();
}

class _ProgressTimelineScreenState extends ConsumerState<ProgressTimelineScreen> {
  static final Map<String, _ProgressCache> _cacheByTargetId = {};

  bool _isLoading = true;
  bool _hasCachedData = false;
  Thesis? _thesis;
  TopicSubmission? _latestTopic;

  // ML State (Linear Regression & Logistic Regression) + Gemini AI Coach
  bool _isLoadingMl = false;
  CompletionTimePrediction? _completionPrediction;
  OntimeRiskPrediction? _ontimePrediction;
  String? _mlError;
  int _totalConsultations = 0;
  int _daysSinceStart = 0;
  AiStudyPlan? _studyPlan;
  bool _isLoadingCoach = false;
  String? _coachError;
  SupabaseService? _supabaseService;
  RealtimeChannel? _realtimeChannel;

  static const List<String> _defaultStageNames = [
    'Pengajuan Topik',
    'Proposal Skripsi',
    'Seminar Proposal',
    'Pengumpulan Data',
    'Analisis Data',
    'Penyusunan Naskah',
    'Seminar Hasil',
    'Sidang Akhir',
  ];

  @override
  void initState() {
    super.initState();
    _restoreFromCache();
    _loadProgress();
    _setupRealtime();
  }

  String get _targetId {
    final user = ref.read(authControllerProvider).userProfile;
    return widget.studentId ?? user?.id ?? '';
  }

  void _restoreFromCache() {
    final targetId = _targetId;
    if (targetId.isEmpty) return;
    final cached = _cacheByTargetId[targetId];
    if (cached == null) return;

    _thesis = cached.thesis;
    _latestTopic = cached.latestTopic;
    _completionPrediction = cached.completionPrediction;
    _ontimePrediction = cached.ontimePrediction;
    _totalConsultations = cached.totalConsultations;
    _daysSinceStart = cached.daysSinceStart;
    _isLoading = false;
    _hasCachedData = true;
  }

  void _setupRealtime() {
    final targetId = _targetId;
    if (targetId.isEmpty) return;
    _supabaseService = ref.read(supabaseServiceProvider);
    _realtimeChannel = _supabaseService!.subscribeToTables(
      channelName: 'realtime-progress-$targetId',
      tables: ['theses', 'thesis_progress', 'topic_submissions'],
      onChange: () {
        if (mounted) _loadProgress();
      },
    );
  }

  @override
  void dispose() {
    _supabaseService?.removeRealtimeChannel(_realtimeChannel);
    super.dispose();
  }

  Future<void> _loadProgress() async {
    if (!_hasCachedData && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final targetId = _targetId;
      final service = ref.read(supabaseServiceProvider);

      Thesis? thesisData;
      TopicSubmission? latestTopic;
      List<TopicSubmission> topics = [];
      List<Consultation> consults = [];
      if (targetId.isNotEmpty) {
        final results = await Future.wait<dynamic>([
          service.fetchStudentThesis(targetId),
          service.fetchTopics(studentId: targetId).catchError((_) => <TopicSubmission>[]),
          service.fetchConsultations(studentId: targetId).catchError((_) => <Consultation>[]),
        ]);
        thesisData = results[0] as Thesis?;
        topics = results[1] as List<TopicSubmission>;
        consults = results[2] as List<Consultation>;
        if (thesisData == null && topics.isNotEmpty) {
          latestTopic = topics.first;
        }
      }

      if (targetId.isNotEmpty) {
        _cacheByTargetId.putIfAbsent(targetId, _ProgressCache.new)
          ..thesis = thesisData
          ..latestTopic = latestTopic;
      }

      if (mounted) {
        setState(() {
          _thesis = thesisData;
          _latestTopic = latestTopic;
          if (thesisData == null) {
            _completionPrediction = null;
            _ontimePrediction = null;
          }
          _mlError = null;
          _isLoading = false;
          _hasCachedData = true;
        });

        // Jalankan prediksi ML hanya jika mahasiswa sudah memiliki data skripsi aktif
        if (thesisData != null) {
          _runMlPredictions(
            targetId,
            thesisData,
            prefetchedConsults: consults,
            prefetchedTopics: topics,
          );
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _runMlPredictions(
    String studentId,
    Thesis thesis, {
    List<Consultation>? prefetchedConsults,
    List<TopicSubmission>? prefetchedTopics,
  }) async {
    if (thesis.overallProgressPercentage >= 100.0) return;

    setState(() {
      _isLoadingMl = true;
      _mlError = null;
    });

    try {
      final service = ref.read(supabaseServiceProvider);
      final mlApi = ref.read(mlApiServiceProvider);

      List<Consultation> consults = prefetchedConsults ?? [];
      List<TopicSubmission> topics = prefetchedTopics ?? [];
      if (prefetchedConsults == null || prefetchedTopics == null) {
        try {
          final fetched = await Future.wait([
            service.fetchConsultations(studentId: studentId),
            service.fetchTopics(studentId: studentId),
          ]);
          consults = fetched[0] as List<Consultation>;
          topics = fetched[1] as List<TopicSubmission>;
        } catch (_) {}
      }

      final summary = await mlApi.computeAndPredictThesisProgress(
        thesis: thesis,
        consults: consults,
        topics: topics,
      );

      if (studentId.isNotEmpty) {
        _cacheByTargetId.putIfAbsent(studentId, _ProgressCache.new)
          ..completionPrediction = summary.completionPrediction
          ..ontimePrediction = summary.ontimePrediction
          ..totalConsultations = summary.totalConsultations
          ..daysSinceStart = summary.daysSinceStart;
      }

      if (mounted) {
        setState(() {
          _completionPrediction = summary.completionPrediction;
          _ontimePrediction = summary.ontimePrediction;
          _totalConsultations = summary.totalConsultations;
          _daysSinceStart = summary.daysSinceStart;
          _isLoadingMl = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMl = false;
          _mlError = 'Gagal memuat prediksi ML ($e). Pastikan server FastAPI di ml_api sedang aktif di localhost:8000.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEmbeddedDetail = widget.studentId != null;
    final isDesktop = BentoResponsive.isDesktop(context);

    if (_isLoading) {
      return BentoShell(
        activeRoute: isEmbeddedDetail ? '/lecturer/students' : '/student/progress',
        title: 'Roadmap 8 Tahap Skripsi',
        subtitle: 'Pantau milestone akademik Anda dari pengajuan topik hingga sidang akhir',
        showBottomNav: !isEmbeddedDetail,
        showBackOnMobile: isEmbeddedDetail,
        child: const LoadingShimmer(),
      );
    }

    final overallPct = _thesis?.overallProgressPercentage ?? 0.0;
    final currentStage = _thesis?.currentStageOrder ?? 1;

    // Build the stages list
    List<Map<String, dynamic>> stagesList = [];
    if (_thesis != null && _thesis!.stages.isNotEmpty) {
      stagesList = _thesis!.stages.map((st) {
        return {
          'order': st.stageOrder,
          'name': st.stageName,
          'status': st.status == StageStatus.completed
              ? 'COMPLETED'
              : (st.status == StageStatus.inProgress ? 'IN_PROGRESS' : 'NOT_STARTED'),
          'notes': st.studentNotes,
        };
      }).toList();
    } else {
      final topicInReview = _latestTopic != null &&
          (_latestTopic!.status == TopicStatus.submitted ||
              _latestTopic!.status == TopicStatus.underReview ||
              _latestTopic!.status == TopicStatus.revision);
      stagesList = List.generate(8, (i) {
        final isStage1Active = i == 0 && topicInReview;
        return {
          'order': i + 1,
          'name': _defaultStageNames[i],
          'status': isStage1Active ? 'IN_PROGRESS' : 'NOT_STARTED',
          'notes': isStage1Active
              ? 'Pengajuan topik Anda sedang ditinjau oleh Dosen Pembimbing.'
              : null,
        };
      });
    }

    final completedCount = stagesList.where((s) => s['status'] == 'COMPLETED').length;

    final heroCard = AppCard(
      backgroundColor: AppColors.white,
      padding: const EdgeInsets.all(20),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOPIK SKRIPSI AKTIF',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _thesis?.title ??
                          (_latestTopic?.title ?? 'Belum Ada Skripsi Aktif'),
                      style: AppTheme.displayFont(
                        fontSize: isDesktop ? 19 : 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  BentoCountUpText(
                    value: overallPct,
                    decimals: 1,
                    suffix: '%',
                    style: AppTheme.displayFont(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    '$completedCount/8 Tahap',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate500,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          BentoProgressBar(
            value: overallPct / 100.0,
            height: 8,
            color: AppColors.primary,
            backgroundColor: AppColors.slate100,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$completedCount dari 8 Tahap Selesai',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.slate500,
                  ),
                ),
              ),
              BentoPillBadge(
                label: _thesis == null
                    ? 'Belum Dimulai: Tahap 1'
                    : (overallPct >= 100.0
                        ? 'Skripsi Selesai'
                        : 'Sedang Berjalan: Tahap $currentStage'),
                color: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
              ),
            ],
          ),
        ],
      ),
    );

    final noticeBanner = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Persetujuan Dosen: Tahap baru roadmap hanya akan dibuka setelah tahapan berjalan disetujui secara resmi oleh Dosen Pembimbing.',
              style: TextStyle(fontSize: 12, color: AppColors.primaryDark, height: 1.4),
            ),
          ),
        ],
      ),
    );

    final timelineList = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Roadmap 8 Tahap',
                style: AppTheme.displayFont(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
              ),
              const Text(
                '8 Tahapan',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.slate500,
                ),
              ),
            ],
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stagesList.length,
          itemBuilder: (context, index) {
            final stage = stagesList[index];
            final isLast = index == stagesList.length - 1;
            final status = stage['status'] as String;
            final notes = (stage['notes'] as String?)?.trim();
            final isCompleted = status == 'COMPLETED';
            final isInProgress = status == 'IN_PROGRESS';

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 28,
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        _buildTimelineNode(status),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              color: isCompleted
                                  ? AppColors.success.withValues(alpha: 0.45)
                                  : AppColors.slate200,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                      child: AppCard(
                        onTap: () {
                          final msg = isCompleted
                              ? 'Tahap ini telah disetujui Dosen Pembimbing.'
                              : (isInProgress
                                  ? 'Tahap ini sedang berjalan. Tunggu persetujuan Dosen untuk beralih ke tahap berikutnya.'
                                  : 'Tahap ini terkunci hingga tahap sebelumnya disetujui.');
                          AppSnackBar.info(
                            context,
                            '$msg${notes != null && notes.isNotEmpty ? "\nCatatan: $notes" : ""}',
                          );
                        },
                        border: isInProgress
                            ? Border.all(
                                color: AppColors.primary.withValues(alpha: 0.6),
                                width: 1.5,
                              )
                            : null,
                        backgroundColor: isInProgress
                            ? AppColors.primaryLight.withValues(alpha: 0.45)
                            : AppColors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${stage['order']}. ${stage['name']}',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: isInProgress ? FontWeight.w700 : FontWeight.w600,
                                      color: status == 'NOT_STARTED'
                                          ? AppColors.slate500
                                          : AppColors.slate900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge.fromStatus(status),
                              ],
                            ),
                            if (isInProgress) ...[
                              const SizedBox(height: 6),
                              Text(
                                (notes != null && notes.isNotEmpty)
                                    ? notes
                                    : 'Menunggu persetujuan Dosen Pembimbing untuk lanjut ke tahap berikutnya.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.slate600,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );

    return BentoShell(
      activeRoute: isEmbeddedDetail ? '/lecturer/students' : '/student/progress',
      title: 'Roadmap 8 Tahap Skripsi',
      subtitle: 'Pantau milestone akademik Anda dari pengajuan topik hingga sidang akhir',
      titleBadge: BentoPillBadge(
        label: 'Progres: ${overallPct.toStringAsFixed(1)}% ($completedCount/8)',
        color: AppColors.primary,
        backgroundColor: AppColors.primaryLight,
      ),
      showBottomNav: !isEmbeddedDetail,
      showBackOnMobile: isEmbeddedDetail,
      onRefresh: _loadProgress,
      child: isDesktop
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heroCard.animate().fadeIn(duration: 260.ms).slideY(begin: 0.03, end: 0),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: timelineList.animate().fadeIn(delay: 70.ms, duration: 280.ms),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          noticeBanner,
                          const SizedBox(height: 16),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            child: _buildMlPredictionsCard(),
                          ),
                        ],
                      ).animate().fadeIn(delay: 120.ms, duration: 280.ms),
                    ),
                  ],
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                noticeBanner,
                const SizedBox(height: 14),
                heroCard.animate().fadeIn(duration: 260.ms),
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: _buildMlPredictionsCard(),
                ),
                const SizedBox(height: 20),
                timelineList.animate().fadeIn(delay: 90.ms, duration: 280.ms),
                const SizedBox(height: 16),
              ],
            ),
    );
  }

  Widget _buildTimelineNode(String status) {
    if (status == 'COMPLETED') {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check_rounded, size: 15, color: AppColors.white),
      );
    }
    if (status == 'IN_PROGRESS') {
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.28),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Icon(Icons.sync_rounded, size: 15, color: AppColors.white),
      );
    }
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.slate300, width: 1.5),
      ),
      child: const Icon(Icons.lock_outline_rounded, size: 13, color: AppColors.slate400),
    );
  }

  // ===========================================================================
  // ML Prediction Cards (Linear Regression & Logistic Regression)
  // ===========================================================================

  Widget _buildMlPredictionsCard() {
    final hasData = _completionPrediction != null && _ontimePrediction != null;

    return AppCard(
      backgroundColor: AppColors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const AppSvgIcon(
                  AppIcons.stars,
                  color: AppColors.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Progress Analytics',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Prediksi waktu (Linear Reg.) & risiko keterlambatan (Logistic Reg.)',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.slate500,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isLoadingMl)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                ),
            ],
          ),

          // Notice jika belum ada skripsi aktif
          if (_thesis == null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.slate200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.hourglass_empty_rounded, color: AppColors.slate500, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Prediksi estimasi selesai & risiko kelulusan akan aktif setelah pengajuan topik Anda disetujui dosen pembimbing.',
                      style: TextStyle(fontSize: 12, color: AppColors.slate600, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Loading Indicator
          if (_isLoadingMl && !hasData) ...[
            const SizedBox(height: 16),
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Menghitung prediksi dengan model Machine Learning...',
                      style: TextStyle(fontSize: 12, color: AppColors.slate600),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Error Display
          if (_mlError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppColors.danger, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _mlError!,
                      style: const TextStyle(fontSize: 12, color: AppColors.danger, height: 1.3),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      if (_thesis != null) {
                        final user = ref.read(authControllerProvider).userProfile;
                        final targetId = widget.studentId ?? user?.id ?? '';
                        _runMlPredictions(targetId, _thesis!);
                      }
                    },
                    child: const Text('Coba Lagi', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          ],

          // Predictions Content (Side-by-side panels matching Stitch layout)
          if (hasData) ...[
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildEstimatedCompletionPanel(_completionPrediction!)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildOntimeRiskPanel(_ontimePrediction!)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.slate200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem('Durasi Skripsi', '$_daysSinceStart Hari'),
                  Container(width: 1, height: 22, color: AppColors.slate200),
                  _buildStatItem('Total Konsultasi', '$_totalConsultations Kali'),
                  Container(width: 1, height: 22, color: AppColors.slate200),
                  _buildStatItem(
                    'Penyelesaian',
                    '${(_thesis?.overallProgressPercentage ?? 0).toStringAsFixed(0)}%',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildAiActionCoachSection(),
          ],
        ],
      ),
    );
  }

  Future<void> _generateStudyPlan() async {
    final thesis = _thesis;
    if (thesis == null) return;
    final stageIdx =
        (thesis.currentStageOrder - 1).clamp(0, _defaultStageNames.length - 1);
    final stageName = _defaultStageNames[stageIdx];

    setState(() {
      _isLoadingCoach = true;
      _coachError = null;
    });

    try {
      final mlApi = ref.read(mlApiServiceProvider);
      final plan = await mlApi.generateStudyPlanWithAi(
        thesisTitle: thesis.title,
        currentStageOrder: thesis.currentStageOrder,
        currentStageName: stageName,
        overallProgressPercentage: thesis.overallProgressPercentage,
        estimatedDaysRemaining: _completionPrediction?.predictedDays.round() ?? 60,
        riskLevel: _ontimePrediction?.riskLevel ?? 'LOW',
        ontimeProbability: _ontimePrediction?.probabilityOnTime ?? 0.85,
        totalConsultations: _totalConsultations,
      );
      if (mounted) {
        setState(() {
          _studyPlan = plan;
          _isLoadingCoach = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCoach = false;
          _coachError = 'Gagal memuat rencana aksi AI: $e';
        });
      }
    }
  }

  Widget _buildAiActionCoachSection() {
    if (_studyPlan == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _isLoadingCoach ? null : _generateStudyPlan,
            icon: _isLoadingCoach
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  )
                : const Icon(
                    Icons.checklist_rtl_rounded,
                    size: 17,
                    color: AppColors.accent,
                  ),
            label: Text(
              _isLoadingCoach
                  ? 'Menyusun Rencana Aksi AI...'
                  : 'Susun Rencana Aksi Minggu Ini (AI)',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.accentLight,
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
              side: BorderSide(color: AppColors.accent.withValues(alpha: 0.28)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
          if (_coachError != null) ...[
            const SizedBox(height: 8),
            Text(
              _coachError!,
              style: const TextStyle(fontSize: 11.5, color: AppColors.danger),
            ),
          ],
        ],
      );
    }

    final plan = _studyPlan!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppSvgIcon(
                AppIcons.starsMinimal,
                size: 16,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'AI Action Plan Coach • Minggu Ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.accent,
                  ),
                ),
              ),
              InkWell(
                onTap: _isLoadingCoach ? null : _generateStudyPlan,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.refresh_rounded, size: 15, color: AppColors.accent),
                ),
              ),
            ],
          ),
          if (plan.mainFocus.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              plan.mainFocus,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.slate800,
                height: 1.4,
              ),
            ),
          ],
          if (plan.weeklySteps.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...plan.weeklySteps.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.key + 1}.',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.slate800,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
          if (plan.prepForConsultation.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Siapkan bimbingan: ${plan.prepForConsultation}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.slate800),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.slate500),
        ),
      ],
    );
  }

  Widget _buildEstimatedCompletionPanel(CompletionTimePrediction pred) {
    final days = pred.predictedDays.round();
    final weeks = pred.predictedWeeks.toStringAsFixed(1);
    final monthsApprox = (days / 30.0).toStringAsFixed(1);
    final durationSubtitle = days >= 30 ? '~$monthsApprox bln' : '~$weeks mg';
    final targetDate = DateTime.now().add(Duration(days: days));
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final formattedTarget = '${targetDate.day} ${months[targetDate.month]} ${targetDate.year}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 13, color: AppColors.slate500),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Estimasi Selesai',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.slate500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$days Hari',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Target: $formattedTarget ($durationSubtitle)',
            style: const TextStyle(fontSize: 11, color: AppColors.slate500),
          ),
        ],
      ),
    );
  }

  Widget _buildOntimeRiskPanel(OntimeRiskPrediction risk) {
    Color riskColor;
    Color riskBg;
    IconData riskIcon;

    switch (risk.riskLevel.toUpperCase()) {
      case 'HIGH':
        riskColor = AppColors.danger;
        riskBg = AppColors.dangerLight;
        riskIcon = Icons.warning_rounded;
        break;
      case 'MEDIUM':
        riskColor = AppColors.warning;
        riskBg = AppColors.warningLight;
        riskIcon = Icons.error_outline_rounded;
        break;
      case 'LOW':
      default:
        riskColor = AppColors.success;
        riskBg = AppColors.successLight;
        riskIcon = Icons.check_circle_outline_rounded;
        break;
    }

    final pOnTime = (risk.probabilityOnTime * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.speed_rounded, size: 14, color: AppColors.slate500),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Tepat Waktu',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.slate500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$pOnTime%',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.slate900,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: riskBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(riskIcon, size: 12, color: riskColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    risk.riskLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: riskColor,
                    ),
                    overflow: TextOverflow.ellipsis,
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
