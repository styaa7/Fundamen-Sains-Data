import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/topic_model.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/services/ml_api_service.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class TopicDetailScreen extends ConsumerStatefulWidget {
  final String topicId;

  const TopicDetailScreen({super.key, required this.topicId});

  @override
  ConsumerState<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends ConsumerState<TopicDetailScreen> {
  TopicSubmission? _topic;
  bool _isLoadingTopic = true;
  bool _isActionLoading = false;
  String? _errorMessage;

  // AI Insights State
  bool _isAnalyzingAi = false;
  TopicQualityPrediction? _qualityPrediction;
  TopicCategoryPrediction? _categoryPrediction;
  String? _aiError;

  @override
  void initState() {
    super.initState();
    _loadTopicData();
  }

  Future<void> _loadTopicData() async {
    setState(() {
      _isLoadingTopic = true;
      _errorMessage = null;
    });

    final service = ref.read(supabaseServiceProvider);

    try {
      TopicSubmission? loadedTopic;
      if (widget.topicId.isNotEmpty) {
        loadedTopic = await service.fetchTopicById(widget.topicId);
      } else {
        final user = ref.read(authControllerProvider).userProfile;
        if (user != null) {
          final list = await service.fetchTopics(studentId: user.id);
          if (list.isNotEmpty) {
            loadedTopic = list.first;
          }
        }
      }

      if (mounted) {
        setState(() {
          _topic = loadedTopic;
          _isLoadingTopic = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoadingTopic = false;
        });
      }
    }
  }

  Future<void> _handleLecturerReview(String action) async {
    if (_topic == null) return;
    final feedbackController = TextEditingController();
    final quickTemplates = action == 'APPROVE'
        ? <String>[
            'Topik relevan dan metodologi jelas. Silakan lanjutkan penyusunan proposal Bab I–III.',
            'Disetujui, lengkapi referensi jurnal 5 tahun terakhir saat menyusun proposal.',
          ]
        : action == 'REVISION'
            ? <String>[
                'Pertajam rumusan masalah agar lebih spesifik dan terukur.',
                'Jelaskan metode, sumber data, dan metrik evaluasi secara lebih rinci.',
                'Perkuat latar belakang dengan data atau penelitian terdahulu terbaru.',
              ]
            : <String>[
                'Topik terlalu umum / sudah banyak diteliti tanpa kebaruan yang jelas.',
                'Ruang lingkup tidak sesuai bidang program studi, silakan ajukan topik baru.',
              ];

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Konfirmasi Review ($action)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Berikan catatan atau feedback untuk mahasiswa:'),
              const SizedBox(height: 10),
              const Text(
                'Template Catatan Cepat:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: quickTemplates.map((tpl) {
                  return ActionChip(
                    label: Text(
                      tpl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                    backgroundColor: AppColors.primaryLight,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                    onPressed: () {
                      final current = feedbackController.text.trim();
                      feedbackController.text =
                          current.isEmpty ? tpl : '$current\n• $tpl';
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: feedbackController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Tuliskan catatan evaluasi di sini...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Kirim Review'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() => _isActionLoading = true);
      try {
        await ref.read(supabaseServiceProvider).reviewTopic(
              topicId: _topic!.id,
              action: action,
              feedback: feedbackController.text.trim(),
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                backgroundColor: AppColors.success,
                content: Text('Review $action berhasil disimpan')),
          );
          _loadTopicData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                backgroundColor: AppColors.danger, content: Text('Error: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isActionLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).userProfile;
    final isLecturer = user?.role == UserRole.dosen;

    return BentoShell(
      activeRoute: isLecturer ? '/lecturer/submissions' : '/student/topic',
      title: 'Detail Pengajuan Topik',
      subtitle: 'Tinjauan isi usulan topik, AI Topic Insights, dan keputusan pembimbing',
      showBottomNav: false,
      showBackOnMobile: true,
      useScrollView: false,
      desktopMaxWidth: 920,
      child: _isLoadingTopic
          ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: LoadingShimmer(),
            )
          : _topic == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.description_outlined,
                            size: 64, color: AppColors.slate300),
                        const SizedBox(height: 16),
                        const Text(
                          'Pengajuan Topik Tidak Ditemukan',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.slate800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage ??
                              'Belum ada data pengajuan topik yang tersimpan.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.slate500),
                        ),
                        const SizedBox(height: 20),
                        AppButton(
                          label: 'Kembali',
                          onPressed: () => context.pop(),
                        ),
                      ],
                    ),
                  ),
                )
              : ((isLecturer || user?.role == UserRole.admin) &&
                      _topic!.status == TopicStatus.draft)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_outline,
                                size: 64, color: AppColors.slate300),
                            const SizedBox(height: 16),
                            const Text(
                              'Draf Bersifat Pribadi',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slate800),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Topik ini masih berupa draf dan hanya dapat dilihat serta diedit oleh mahasiswa yang bersangkutan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 13, color: AppColors.slate500),
                            ),
                            const SizedBox(height: 20),
                            AppButton(
                              label: 'Kembali',
                              onPressed: () => context.pop(),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Card
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    StatusBadge.fromStatus(
                                        _topic!.status.name.toUpperCase()),
                                    Text(
                                        AppDateFormat.formatDateTime(
                                            _topic!.createdAt),
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.slate400)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _topic!.title,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.slate900),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Oleh: ${_topic!.studentName ?? "Mahasiswa Bimbingan"}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Content Sections
                          _DetailSection(
                            title: 'Latar Belakang',
                            content: _topic!.background.isNotEmpty
                                ? _topic!.background
                                : '-',
                          ),
                          const SizedBox(height: 12),
                          _DetailSection(
                            title: 'Rumusan Masalah',
                            content: _topic!.problemFormulation.isNotEmpty
                                ? _topic!.problemFormulation
                                : '-',
                          ),
                          const SizedBox(height: 12),
                          _DetailSection(
                            title: 'Tujuan Penelitian',
                            content: _topic!.researchObjective.isNotEmpty
                                ? _topic!.researchObjective
                                : '-',
                          ),
                          const SizedBox(height: 12),
                          _DetailSection(
                            title: 'Rencana Metodologi',
                            content: _topic!.methodology.isNotEmpty
                                ? _topic!.methodology
                                : '-',
                          ),
                          const SizedBox(height: 16),

                          // AI Insights (Naive Bayes & SVM)
                          _buildAiInsightCard(
                            isReviewer: isLecturer || user?.role == UserRole.admin,
                          ),
                          const SizedBox(height: 16),

                          // Lecturer Feedback Section if available
                          if (_topic!.lecturerFeedback != null &&
                              _topic!.lecturerFeedback!.isNotEmpty) ...[
                            _buildLecturerFeedbackBox(
                              status: _topic!.status,
                              feedback: _topic!.lecturerFeedback!,
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Student Action Bar (Draf / Revisi)
                          if (!isLecturer &&
                              (_topic!.status == TopicStatus.draft ||
                                  _topic!.status == TopicStatus.revision)) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: _topic!.status == TopicStatus.revision
                                    ? AppColors.warningLight
                                    : AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _topic!.status == TopicStatus.revision
                                      ? AppColors.warning.withValues(alpha: 0.4)
                                      : AppColors.primary
                                          .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _topic!.status == TopicStatus.revision
                                        ? Icons.warning_amber_rounded
                                        : Icons.info_outline_rounded,
                                    color:
                                        _topic!.status == TopicStatus.revision
                                            ? const Color(0xFFD97706)
                                            : AppColors.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _topic!.status == TopicStatus.revision
                                          ? 'Dosen meminta perbaikan pada topik ini. Lengkapi catatan revisi di atas lalu ajukan ulang.'
                                          : 'Pengajuan ini berstatus Draf. Anda dapat melengkapi atau mengubah rincian usulan dan langsung mengajukannya.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _topic!.status ==
                                                TopicStatus.revision
                                            ? const Color(0xFF92400E)
                                            : AppColors.slate700,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            AppButton(
                              label: _topic!.status == TopicStatus.revision
                                  ? 'Revisi & Ajukan Ulang Topik'
                                  : 'Lanjutkan & Ajukan Draf',
                              icon: Icons.edit_rounded,
                              isFullWidth: true,
                              onPressed: () async {
                                final updated = await context.push(
                                    '/student/topic/edit/${_topic!.id}',
                                    extra: _topic);
                                if (updated == true || mounted) {
                                  _loadTopicData();
                                }
                              },
                              type: ButtonType.primary,
                            ),
                            const SizedBox(height: 20),
                          ],

                          // Lecturer Action Bar
                          if (isLecturer &&
                              (_topic!.status == TopicStatus.submitted ||
                                  _topic!.status ==
                                      TopicStatus.underReview)) ...[
                            const Text('Aksi Review Dosen',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.slate900)),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: AppButton(
                                    label: 'Setujui',
                                    onPressed: () =>
                                        _handleLecturerReview('APPROVED'),
                                    type: ButtonType.primary,
                                    isLoading: _isActionLoading,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AppButton(
                                    label: 'Revisi',
                                    onPressed: () =>
                                        _handleLecturerReview('REVISION'),
                                    type: ButtonType.secondary,
                                    isLoading: _isActionLoading,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AppButton(
                                    label: 'Tolak',
                                    onPressed: () =>
                                        _handleLecturerReview('REJECTED'),
                                    type: ButtonType.danger,
                                    isLoading: _isActionLoading,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
    );
  }

  Future<void> _runAiAnalysis() async {
    if (_topic == null) return;
    setState(() {
      _isAnalyzingAi = true;
      _aiError = null;
    });

    try {
      final mlApi = ref.read(mlApiServiceProvider);
      final results = await Future.wait([
        mlApi.predictTopicQuality(
          title: _topic!.title,
          background: _topic!.background.isNotEmpty
              ? _topic!.background
              : _topic!.title,
          problemFormulation: _topic!.problemFormulation.isNotEmpty
              ? _topic!.problemFormulation
              : _topic!.title,
          methodology: _topic!.methodology.isNotEmpty
              ? _topic!.methodology
              : _topic!.title,
        ),
        mlApi.predictTopicCategory(
          title: _topic!.title,
          description: _topic!.description.isNotEmpty
              ? _topic!.description
              : (_topic!.background.isNotEmpty
                  ? _topic!.background
                  : _topic!.title),
          methodology: _topic!.methodology,
        ),
      ]);

      if (mounted) {
        setState(() {
          _qualityPrediction = results[0] as TopicQualityPrediction;
          _categoryPrediction = results[1] as TopicCategoryPrediction;
          _isAnalyzingAi = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAnalyzingAi = false;
          _aiError =
              'Gagal memuat analisis AI ($e). Pastikan server ml_api sedang aktif di localhost:8000.';
        });
      }
    }
  }

  Widget _buildLecturerFeedbackBox({
    required TopicStatus status,
    required String feedback,
  }) {
    final isRevision = status == TopicStatus.revision;
    final isRejected = status == TopicStatus.rejected;

    final Color bg = isRevision
        ? AppColors.warningLight
        : (isRejected
            ? AppColors.dangerLight
            : AppColors.primaryLight.withValues(alpha: 0.45));
    final Color borderColor = isRevision
        ? AppColors.warning.withValues(alpha: 0.45)
        : (isRejected
            ? AppColors.danger.withValues(alpha: 0.35)
            : AppColors.primary.withValues(alpha: 0.25));
    final Color accentColor = isRevision
        ? const Color(0xFFB45309)
        : (isRejected ? AppColors.danger : AppColors.primary);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.feedback_outlined, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Text(
                isRevision
                    ? 'Catatan Revisi Dosen:'
                    : 'Catatan Evaluasi Dosen:',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accentColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            feedback,
            style: const TextStyle(
                fontSize: 13, color: AppColors.slate800, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildAiInsightCard({required bool isReviewer}) {
    final hasResults =
        _qualityPrediction != null && _categoryPrediction != null;

    return AppCard(
      backgroundColor: AppColors.white,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Topic Insights (Naive Bayes & SVM)',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isReviewer
                          ? 'Asisten pra-evaluasi untuk membantu tinjauan akademik dosen pembimbing'
                          : 'Pra-evaluasi mandiri untuk mematangkan usulan sebelum direview dosen',
                      style: const TextStyle(fontSize: 11, color: AppColors.slate500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasResults && !_isAnalyzingAi)
            AppButton(
              label: isReviewer ? 'Jalankan Analisis Review AI' : 'Jalankan Analisis AI',
              icon: Icons.psychology_rounded,
              isFullWidth: true,
              onPressed: _runAiAnalysis,
              type: ButtonType.primary,
            ),
          if (_isAnalyzingAi)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppColors.primary)),
                    const SizedBox(width: 10),
                    Text(
                      isReviewer
                          ? 'Menyusun ringkasan evaluasi topik untuk dosen...'
                          : 'Mengevaluasi kelayakan & kategori topik Anda...',
                      style: const TextStyle(fontSize: 12, color: AppColors.slate600),
                    ),
                  ],
                ),
              ),
            ),
          if (_aiError != null) ...[
            const SizedBox(height: 8),
            Text(_aiError!,
                style: const TextStyle(fontSize: 12, color: AppColors.danger)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _runAiAnalysis,
              child: const Text('Coba Lagi', style: TextStyle(fontSize: 12)),
            ),
          ],
          if (hasResults) ...[
            const SizedBox(height: 4),
            _buildQualitySubPanel(_qualityPrediction!, isReviewer: isReviewer),
            const SizedBox(height: 10),
            _buildCategorySubPanel(_categoryPrediction!, isReviewer: isReviewer),
          ],
        ],
      ),
    );
  }

  Widget _buildQualitySubPanel(
    TopicQualityPrediction quality, {
    required bool isReviewer,
  }) {
    final status = quality.predictedStatus.toUpperCase();
    final Color badgeBg = status == 'APPROVED'
        ? AppColors.successLight
        : (status == 'NEEDS_LECTURER_REVIEW'
            ? AppColors.primaryLight
            : (status == 'REVISION'
                ? AppColors.warningLight
                : AppColors.dangerLight));
    final Color badgeFg = status == 'APPROVED'
        ? AppColors.success
        : (status == 'NEEDS_LECTURER_REVIEW'
            ? AppColors.primary
            : (status == 'REVISION'
                ? const Color(0xFFD97706)
                : AppColors.danger));
    final IconData badgeIcon = status == 'APPROVED'
        ? Icons.check_circle_outline_rounded
        : (status == 'NEEDS_LECTURER_REVIEW'
            ? Icons.rate_review_outlined
            : (status == 'REVISION'
                ? Icons.edit_note_rounded
                : Icons.warning_amber_rounded));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Evaluasi Kualitas Topik (Naive Bayes)',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate700),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 13, color: badgeFg),
                    const SizedBox(width: 4),
                    Text(
                      quality.localizedLabel(forLecturer: isReviewer),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: badgeFg),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.slate200),
            ),
            child: Text(
              quality.localizedFeedback(forLecturer: isReviewer),
              style: const TextStyle(
                  fontSize: 12, color: AppColors.slate700, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySubPanel(
    TopicCategoryPrediction category, {
    required bool isReviewer,
  }) {
    final confidencePct = (category.confidence * 100).toStringAsFixed(1);
    final recommended = category.recommendedLecturers;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kategori Topik (SVM)',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate700),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.label_outline_rounded,
                        size: 13, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      category.predictedCategory,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isReviewer
                ? (recommended.isNotEmpty
                    ? 'Bidang riset terdeteksi: ${category.predictedCategory} ($confidencePct% kecocokan). Kelompok kepakaran relevan: ${recommended.join(", ")}.'
                    : 'Bidang riset terdeteksi: ${category.predictedCategory} ($confidencePct% kecocokan).')
                : (recommended.isNotEmpty
                    ? 'Rekomendasi Calon Dosen Pembimbing: ${recommended.join(", ")} ($confidencePct% Match)'
                    : 'Tingkat kecocokan kategori topik Anda: $confidencePct%'),
            style: const TextStyle(
                fontSize: 12, color: AppColors.slate600, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final String content;

  const _DetailSection({required this.title, required this.content});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate800)),
          const SizedBox(height: 8),
          Text(content,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.slate600, height: 1.5)),
        ],
      ),
    );
  }
}
