import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/consultation_model.dart';
import '../../../../core/models/thesis_progress_model.dart';
import '../../../../core/models/topic_model.dart';
import '../../../../core/services/ml_api_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class ProgressTimelineScreen extends ConsumerStatefulWidget {
  final String? studentId;

  const ProgressTimelineScreen({super.key, this.studentId});

  @override
  ConsumerState<ProgressTimelineScreen> createState() => _ProgressTimelineScreenState();
}

class _ProgressTimelineScreenState extends ConsumerState<ProgressTimelineScreen> {
  bool _isLoading = true;
  Thesis? _thesis;
  TopicSubmission? _latestTopic;

  // ML State (Linear Regression & Logistic Regression)
  bool _isLoadingMl = false;
  CompletionTimePrediction? _completionPrediction;
  OntimeRiskPrediction? _ontimePrediction;
  String? _mlError;
  int _totalConsultations = 0;
  int _daysSinceStart = 0;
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
    _loadProgress();
    _setupRealtime();
  }

  void _setupRealtime() {
    final user = ref.read(authControllerProvider).userProfile;
    final targetId = widget.studentId ?? user?.id ?? '';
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
    setState(() => _isLoading = true);
    try {
      final user = ref.read(authControllerProvider).userProfile;
      final targetId = widget.studentId ?? user?.id ?? '';
      final service = ref.read(supabaseServiceProvider);

      Thesis? thesisData;
      TopicSubmission? latestTopic;
      if (targetId.isNotEmpty) {
        thesisData = await service.fetchStudentThesis(targetId);
        if (thesisData == null) {
          try {
            final topics = await service.fetchTopics(studentId: targetId);
            if (topics.isNotEmpty) latestTopic = topics.first;
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          _thesis = thesisData;
          _latestTopic = latestTopic;
          _completionPrediction = null;
          _ontimePrediction = null;
          _mlError = null;
          _isLoading = false;
        });

        // Jalankan prediksi ML hanya jika mahasiswa sudah memiliki data skripsi aktif
        if (thesisData != null) {
          _runMlPredictions(targetId, thesisData);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _thesis = null;
          _latestTopic = null;
          _completionPrediction = null;
          _ontimePrediction = null;
          _mlError = null;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _runMlPredictions(String studentId, Thesis thesis) async {
    if (thesis.overallProgressPercentage >= 100.0) return;

    setState(() {
      _isLoadingMl = true;
      _mlError = null;
    });

    try {
      final service = ref.read(supabaseServiceProvider);
      final mlApi = ref.read(mlApiServiceProvider);

      // 1. Ambil data riwayat konsultasi & pengajuan topik mahasiswa (untuk revisi & turnaround riil)
      List<Consultation> consults = [];
      List<TopicSubmission> topics = [];
      try {
        final fetched = await Future.wait([
          service.fetchConsultations(studentId: studentId),
          service.fetchTopics(studentId: studentId),
        ]);
        consults = fetched[0] as List<Consultation>;
        topics = fetched[1] as List<TopicSubmission>;
      } catch (_) {}

      final completedConsults = consults
          .where((c) => c.status == ConsultationStatus.completed)
          .length;
      final totalConsults = completedConsults > 0 ? completedConsults : consults.length;

      final revisionCount = topics.fold<int>(0, (sum, t) => sum + t.revisionCount);

      final reviewDurations = topics
          .where((t) => t.reviewedAt != null)
          .map((t) =>
              t.reviewedAt!.difference(t.createdAt).inHours / 24.0)
          .where((d) => d >= 0)
          .toList();
      final avgTurnaroundDays = reviewDurations.isNotEmpty
          ? (reviewDurations.reduce((a, b) => a + b) / reviewDurations.length)
              .clamp(0.5, 21.0)
          : 3.0;

      // 2. Hitung durasi berjalan sejak awal skripsi
      DateTime? startDate = thesis.createdAt;
      if (startDate == null && thesis.stages.isNotEmpty) {
        final sortedStages = List<ThesisProgressStage>.from(thesis.stages)
          ..sort((a, b) => a.stageOrder.compareTo(b.stageOrder));
        startDate = sortedStages.first.startDate ?? sortedStages.first.completedDate;
      }
      startDate ??= DateTime.now();

      final rawDays = DateTime.now().difference(startDate).inDays.clamp(0, 3650);
      final daysForModel = rawDays < 7 ? 7 : rawDays;

      // 3. Hitung fitur turunan terkalibrasi rata-rata skripsi 4-6 bulan (~150 hari / 8 tahap)
      final currentStage = thesis.currentStageOrder.clamp(1, 8);
      final completedStages = (currentStage - 1).clamp(0, 7);
      const priorDaysPerStage = 20.0; // Baseline 4-6 bulan (~150-160 hari)
      final avgDaysPerStage =
          (rawDays + 4.0 * priorDaysPerStage) / (completedStages + 3.0);

      final consultationFrequency = (rawDays < 14 && totalConsults == 0)
          ? 1.5
          : (totalConsults / (daysForModel / 30.0)).clamp(0.0, 10.0);

      // Standar target 5 bulan = 150 hari untuk 8 tahap (~18.75 hari/tahap)
      final expectedStage = ((rawDays / 18.75).floor() + 1).clamp(1, 8);
      final stageCompletionRate = (currentStage / expectedStage).clamp(0.25, 1.5);

      // 4. Panggil Linear Regression & Logistic Regression secara paralel
      final results = await Future.wait([
        mlApi.predictCompletionTime(
          currentStageOrder: currentStage,
          overallProgressPercentage: thesis.overallProgressPercentage,
          daysSinceStart: daysForModel,
          totalConsultations: totalConsults,
          totalRevisions: revisionCount,
          avgDaysPerStage: double.parse(avgDaysPerStage.toStringAsFixed(1)),
        ),
        mlApi.predictOntimeRisk(
          currentStageOrder: currentStage,
          overallProgressPercentage: thesis.overallProgressPercentage,
          daysSinceStart: daysForModel,
          consultationFrequency: double.parse(consultationFrequency.toStringAsFixed(1)),
          revisionCount: revisionCount,
          stageCompletionRate: double.parse(stageCompletionRate.toStringAsFixed(2)),
          avgLecturerTurnaroundDays: double.parse(avgTurnaroundDays.toStringAsFixed(1)),
        ),
      ]);

      if (mounted) {
        setState(() {
          _completionPrediction = results[0] as CompletionTimePrediction;
          _ontimePrediction = results[1] as OntimeRiskPrediction;
          _totalConsultations = totalConsults;
          _daysSinceStart = rawDays;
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
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.slate50,
        appBar: AppBar(
          title: const Text('Monitoring Progress Skripsi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        body: const Padding(
          padding: EdgeInsets.all(16.0),
          child: LoadingShimmer(),
        ),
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

    return Scaffold(
      backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: const Text('Monitoring Progress Skripsi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadProgress,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Notice Banner
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Persetujuan Dosen: Tahap baru roadmap hanya akan dibuka setelah tahapan berjalan disetujui secara resmi oleh Dosen Pembimbing.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF1E40AF), height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),

              // Gauge Card
              AppCard(
                backgroundColor: AppColors.white,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            _thesis?.title ??
                                (_latestTopic?.title ?? 'Belum Ada Skripsi Aktif'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.slate900,
                              height: 1.35,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${overallPct.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (overallPct / 100.0).clamp(0.0, 1.0),
                        minHeight: 9,
                        backgroundColor: AppColors.slate100,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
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
                        Container(
                          width: 1,
                          height: 12,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          color: AppColors.slate200,
                        ),
                        Text(
                          _thesis == null
                              ? 'Belum Dimulai: Tahap 1'
                              : (overallPct >= 100.0
                                  ? 'Skripsi Selesai'
                                  : 'Sedang Berjalan: Tahap $currentStage'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // === CARD PREDIKSI ML (LINEAR & LOGISTIC REGRESSION) ===
              _buildMlPredictionsCard(),

              const SizedBox(height: 22),

              // Section Header: Roadmap 8 Tahap
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Roadmap 8 Tahap',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900,
                      ),
                    ),
                    Text(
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

              // Timeline List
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
                        // Timeline Line & Node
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

                        // Content Card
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
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.primary,
                                    content: Text(
                                      '$msg ${notes != null && notes.isNotEmpty ? "\nCatatan: $notes" : ""}',
                                    ),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              border: isInProgress
                                  ? Border.all(
                                      color: AppColors.primary.withValues(alpha: 0.55),
                                      width: 1.5,
                                    )
                                  : null,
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
                                            fontSize: 13,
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
          ),
        ),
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
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.accent,
                  size: 19,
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
