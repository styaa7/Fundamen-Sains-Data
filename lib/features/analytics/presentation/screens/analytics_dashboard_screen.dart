import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/services/ml_api_service.dart';
import '../../../../core/widgets/ai_topic_review_card.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/bento_shell.dart';

/// Analytics Dashboard Screen — Unified Light Modern Editorial Bento
///
/// 4 Tab:
///   1. Prediksi Waktu (Linear Regression)
///   2. Risiko Terlambat (Logistic Regression)
///   3. Evaluasi Topik (Naive Bayes)
///   4. Kategori Topik (SVM)
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final MlApiService _mlApi = MlApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _mlApi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BentoShell(
      activeRoute: '/analytics',
      title: 'AI Progress & ML Analytics',
      subtitle: 'Simulasi Prediksi Kelulusan & Evaluasi Topik (Kalibrasi 4–6 Bulan)',
      titleBadge: const BentoPillBadge(
        label: 'ML Aktif • 4 Model',
        color: AppColors.primary,
        backgroundColor: AppColors.primaryLight,
      ),
      showBackOnMobile: true,
      showBottomNav: false,
      useScrollView: false,
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: AppColors.primary,
        indicatorWeight: 3,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.slate500,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        unselectedLabelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
        tabs: const [
          Tab(icon: Icon(Icons.timer_outlined, size: 18), text: 'Prediksi Waktu'),
          Tab(icon: Icon(Icons.shield_outlined, size: 18), text: 'Risiko'),
          Tab(icon: Icon(Icons.fact_check_outlined, size: 18), text: 'Evaluasi Topik'),
          Tab(icon: Icon(Icons.label_outline_rounded, size: 18), text: 'Kategori Topik'),
        ],
      ),
      child: TabBarView(
        controller: _tabController,
        children: [
          _CompletionTimeTab(mlApi: _mlApi),
          _OntimeRiskTab(mlApi: _mlApi),
          _TopicQualityTab(mlApi: _mlApi),
          _TopicCategoryTab(mlApi: _mlApi),
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 1: Linear Regression — Prediksi Waktu Penyelesaian
// =============================================================================
class _CompletionTimeTab extends StatefulWidget {
  final MlApiService mlApi;
  const _CompletionTimeTab({required this.mlApi});

  @override
  State<_CompletionTimeTab> createState() => _CompletionTimeTabState();
}

class _CompletionTimeTabState extends State<_CompletionTimeTab> {
  double _stage = 3;
  double _progress = 37.5;
  double _days = 45;
  double _consultations = 5;
  double _revisions = 1;
  double _avgDays = 20;

  CompletionTimePrediction? _result;
  bool _loading = false;
  String? _error;

  Future<void> _predict() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.mlApi.predictCompletionTime(
        currentStageOrder: _stage.round(),
        overallProgressPercentage: _progress,
        daysSinceStart: _days.round(),
        totalConsultations: _consultations.round(),
        totalRevisions: _revisions.round(),
        avgDaysPerStage: _avgDays,
      );
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = BentoResponsive.isDesktop(context);

    final inputSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBentoPanel(
          title: 'Simulator Parameter Prediksi ML',
          badgeLabel: 'Linear Regression',
          child: Column(
            children: [
              _buildSlider(
                'Tahapan Saat Ini',
                _stage,
                1,
                8,
                7,
                (v) => setState(() => _stage = v),
              ),
              _buildSlider(
                'Progress (%)',
                _progress,
                0,
                100,
                100,
                (v) => setState(() => _progress = v),
                decimals: 1,
              ),
              _buildSlider(
                'Hari Sejak Mulai',
                _days,
                1,
                365,
                364,
                (v) => setState(() => _days = v),
              ),
              _buildSlider(
                'Total Konsultasi',
                _consultations,
                0,
                30,
                30,
                (v) => setState(() => _consultations = v),
              ),
              _buildSlider(
                'Total Revisi',
                _revisions,
                0,
                5,
                5,
                (v) => setState(() => _revisions = v),
              ),
              _buildSlider(
                'Rata-rata Hari/Stage',
                _avgDays,
                5,
                60,
                55,
                (v) => setState(() => _avgDays = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildPredictButton(_predict, _loading, label: 'Hitung Ulang Prediksi'),
      ],
    );

    final resultSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) _buildErrorCard(_error!),
        if (_result != null)
          _buildResultCard(
            icon: Icons.timer_outlined,
            color: AppColors.primary,
            title: 'Estimasi Penyelesaian',
            children: [
              BentoCountUpText(
                value: _result!.predictedDays.toDouble(),
                decimals: 0,
                suffix: ' Hari',
                style: AppTheme.displayFont(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Text(
                '~${(_result!.predictedDays / 30).toStringAsFixed(1)} Bulan • ${_result!.predictedWeeks} Minggu',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate600,
                ),
              ),
              const Divider(color: AppColors.border, height: 24),
              _buildMetricRow('Estimasi Hari', '${_result!.predictedDays} hari'),
              _buildMetricRow('Estimasi Minggu', '${_result!.predictedWeeks} minggu'),
              _buildMetricRow('Model', _result!.model),
            ],
          ).animate().fadeIn(duration: 350.ms)
        else
          _buildEmptyResultHint(
            title: 'Siap Menghitung Estimasi Waktu',
            description:
                'Atur parameter progres, frekuensi konsultasi, dan revisi untuk melihat estimasi durasi penyelesaian skripsi (kalibrasi 4–6 bulan).',
            icon: Icons.schedule_rounded,
          ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Prediksi Durasi Penyelesaian',
            'Memprediksi estimasi hari & minggu penyelesaian skripsi berdasarkan aktivitas bimbingan',
            AppColors.primary,
            Icons.trending_up_rounded,
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 16),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: inputSection),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: resultSection),
              ],
            )
          else ...[
            inputSection,
            const SizedBox(height: 16),
            resultSection,
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 2: Logistic Regression — Risiko Keterlambatan
// =============================================================================
class _OntimeRiskTab extends StatefulWidget {
  final MlApiService mlApi;
  const _OntimeRiskTab({required this.mlApi});

  @override
  State<_OntimeRiskTab> createState() => _OntimeRiskTabState();
}

class _OntimeRiskTabState extends State<_OntimeRiskTab> {
  double _stage = 4;
  double _progress = 50;
  double _days = 90;
  double _consultFreq = 2.0;
  double _revisions = 2;
  double _completionRate = 0.8;
  double _turnaroundDays = 5.0;

  OntimeRiskPrediction? _result;
  bool _loading = false;
  String? _error;

  Future<void> _predict() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.mlApi.predictOntimeRisk(
        currentStageOrder: _stage.round(),
        overallProgressPercentage: _progress,
        daysSinceStart: _days.round(),
        consultationFrequency: _consultFreq,
        revisionCount: _revisions.round(),
        stageCompletionRate: _completionRate,
        avgLecturerTurnaroundDays: _turnaroundDays,
      );
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Color _riskColor(String level) {
    switch (level) {
      case 'HIGH':
        return AppColors.danger;
      case 'MEDIUM':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = BentoResponsive.isDesktop(context);

    final inputSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBentoPanel(
          title: 'Simulator Parameter Risiko',
          badgeLabel: 'Logistic Regression',
          child: Column(
            children: [
              _buildSlider('Tahapan Saat Ini', _stage, 1, 8, 7, (v) => setState(() => _stage = v)),
              _buildSlider('Progress (%)', _progress, 0, 100, 100, (v) => setState(() => _progress = v)),
              _buildSlider('Hari Sejak Mulai', _days, 1, 365, 364, (v) => setState(() => _days = v)),
              _buildSlider('Konsultasi/Bulan', _consultFreq, 0, 5, 50, (v) => setState(() => _consultFreq = v), decimals: 1),
              _buildSlider('Jumlah Revisi', _revisions, 0, 5, 5, (v) => setState(() => _revisions = v)),
              _buildSlider('Stage Completion Rate', _completionRate, 0, 2, 20, (v) => setState(() => _completionRate = v), decimals: 2),
              _buildSlider('Waktu Tunggu Dosen (hari)', _turnaroundDays, 1, 21, 20, (v) => setState(() => _turnaroundDays = v), decimals: 1),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildPredictButton(_predict, _loading, label: 'Simulasi Risiko Kelulusan'),
      ],
    );

    final resultSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) _buildErrorCard(_error!),
        if (_result != null)
          _buildResultCard(
            icon: Icons.shield_outlined,
            color: _riskColor(_result!.riskLevel),
            title: _result!.riskLabel,
            children: [
              Row(
                children: [
                  BentoCountUpText(
                    value: _result!.probabilityOnTime * 100,
                    decimals: 0,
                    suffix: '%',
                    style: AppTheme.displayFont(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: _riskColor(_result!.riskLevel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _result!.prediction == 'TEPAT_WAKTU'
                          ? 'Diproyeksikan Tepat Waktu'
                          : 'Berisiko Mengalami Keterlambatan',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate700,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(color: AppColors.border, height: 22),
              _buildMetricRow('P(Tepat Waktu)', '${(_result!.probabilityOnTime * 100).toStringAsFixed(1)}%'),
              _buildMetricRow('P(Terlambat)', '${(_result!.probabilityLate * 100).toStringAsFixed(1)}%'),
              _buildMetricRow('Level Risiko', _result!.riskLevel),
              const SizedBox(height: 12),
              BentoProgressBar(
                value: _result!.probabilityLate,
                height: 8,
                color: _riskColor(_result!.riskLevel),
                backgroundColor: AppColors.slate100,
              ),
            ],
          ).animate().fadeIn(duration: 350.ms)
        else
          _buildEmptyResultHint(
            title: 'Analisis Probabilitas Kelulusan',
            description:
                'Jalankan simulasi untuk mengevaluasi peluang lulus tepat waktu vs risiko terlambat berdasarkan konsistensi bimbingan.',
            icon: Icons.shield_outlined,
          ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Analisis Risiko Keterlambatan',
            'Klasifikasi probabilitas kelulusan tepat waktu vs risiko keterlambatan',
            AppColors.accent,
            Icons.shield_outlined,
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 16),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: inputSection),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: resultSection),
              ],
            )
          else ...[
            inputSection,
            const SizedBox(height: 16),
            resultSection,
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 3: Naive Bayes — Evaluasi Kualitas Topik
// =============================================================================
class _TopicQualityTab extends StatefulWidget {
  final MlApiService mlApi;
  const _TopicQualityTab({required this.mlApi});

  @override
  State<_TopicQualityTab> createState() => _TopicQualityTabState();
}

class _TopicQualityTabState extends State<_TopicQualityTab> {
  final _titleCtrl = TextEditingController();
  final _bgCtrl = TextEditingController();
  final _problemCtrl = TextEditingController();
  final _methodCtrl = TextEditingController();

  TopicQualityPrediction? _result;
  bool _loading = false;
  AiTopicReview? _aiReview;
  bool _loadingAi = false;
  String? _error;

  Future<void> _predict() async {
    if (_titleCtrl.text.isEmpty ||
        _bgCtrl.text.isEmpty ||
        _problemCtrl.text.isEmpty ||
        _methodCtrl.text.isEmpty) {
      setState(() => _error = 'Semua field harus diisi');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.mlApi.predictTopicQuality(
        title: _titleCtrl.text,
        background: _bgCtrl.text,
        problemFormulation: _problemCtrl.text,
        methodology: _methodCtrl.text,
      );
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _reviewWithGemini() async {
    final title = _titleCtrl.text.trim();
    if (title.length < 5) {
      setState(() => _error = 'Judul minimal 5 karakter untuk ulasan AI');
      return;
    }
    setState(() {
      _loadingAi = true;
      _error = null;
    });
    try {
      final review = await widget.mlApi.reviewTopicWithAi(
        title: title,
        background: _bgCtrl.text.trim(),
        problemFormulation: _problemCtrl.text.trim(),
        methodology: _methodCtrl.text.trim(),
      );
      if (mounted) {
        setState(() {
          _aiReview = review;
          _loadingAi = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loadingAi = false;
        });
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return AppColors.success;
      case 'NEEDS_LECTURER_REVIEW':
        return AppColors.accent;
      case 'REVISION':
        return AppColors.warning;
      default:
        return AppColors.danger;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'APPROVED':
        return Icons.check_circle_outline_rounded;
      case 'NEEDS_LECTURER_REVIEW':
        return Icons.rate_review_outlined;
      case 'REVISION':
        return Icons.edit_note_rounded;
      default:
        return Icons.cancel_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = BentoResponsive.isDesktop(context);

    final inputSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBentoPanel(
          title: 'Draf Rancangan Topik',
          badgeLabel: 'Naive Bayes',
          child: Column(
            children: [
              _buildTextField(_titleCtrl, 'Judul Topik Skripsi', maxLines: 2),
              const SizedBox(height: 12),
              _buildTextField(_bgCtrl, 'Latar Belakang', maxLines: 4),
              const SizedBox(height: 12),
              _buildTextField(_problemCtrl, 'Rumusan Masalah', maxLines: 3),
              const SizedBox(height: 12),
              _buildTextField(_methodCtrl, 'Metodologi', maxLines: 3),
              const SizedBox(height: 8),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildPredictButton(_predict, _loading, label: 'Evaluasi Kualitas Topik'),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _loadingAi ? null : _reviewWithGemini,
            icon: _loadingAi
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  )
                : const AppSvgIcon(
                    AppIcons.magicWand,
                    size: 18,
                    color: AppColors.accent,
                  ),
            label: Text(
              _loadingAi ? 'Meminta Ulasan AI...' : 'Pertajam Topik & Judul (AI)',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.accentLight,
              padding: const EdgeInsets.symmetric(vertical: 13),
              side: BorderSide(color: AppColors.accent.withValues(alpha: 0.28)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );

    final resultSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) _buildErrorCard(_error!),
        if (_aiReview != null) ...[
          AiTopicReviewCard(
            review: _aiReview!,
            onApplyTitle: (newTitle) {
              setState(() => _titleCtrl.text = newTitle);
              AppSnackBar.success(context, 'Judul diperbarui dari saran AI.');
            },
          ),
          const SizedBox(height: 14),
        ],
        if (_result != null)
          _buildResultCard(
            icon: _statusIcon(_result!.predictedStatus),
            color: _statusColor(_result!.predictedStatus),
            title: _result!.predictedLabel,
            children: [
              _buildMetricRow('Status', _result!.predictedStatus),
              ...(_result!.probabilities.entries.map((e) => _buildMetricRow(
                    'P(${e.key})',
                    '${(e.value * 100).toStringAsFixed(1)}%',
                  ))),
              const Divider(color: AppColors.border, height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
                ),
                child: Text(
                  _result!.feedback,
                  style: const TextStyle(
                    color: AppColors.slate800,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ).animate().fadeIn(duration: 350.ms)
        else if (_aiReview == null)
          _buildEmptyResultHint(
            title: 'Pra-Evaluasi Topik Otomatis',
            description:
                'Masukkan judul, latar belakang, rumusan masalah, dan metodologi untuk mendapatkan rekomendasi kelayakan topik.',
            icon: Icons.fact_check_outlined,
          ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Evaluasi Kualitas Topik Skripsi',
            'Pra-evaluasi kelengkapan dan kesiapan topik berbasis Naive Bayes',
            AppColors.warning,
            Icons.fact_check_outlined,
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 16),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: inputSection),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: resultSection),
              ],
            )
          else ...[
            inputSection,
            const SizedBox(height: 16),
            resultSection,
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// TAB 4: SVM — Kategorisasi Bidang Topik
// =============================================================================
class _TopicCategoryTab extends StatefulWidget {
  final MlApiService mlApi;
  const _TopicCategoryTab({required this.mlApi});

  @override
  State<_TopicCategoryTab> createState() => _TopicCategoryTabState();
}

class _TopicCategoryTabState extends State<_TopicCategoryTab> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _methodCtrl = TextEditingController();

  TopicCategoryPrediction? _result;
  bool _loading = false;
  String? _error;

  Future<void> _predict() async {
    if (_titleCtrl.text.isEmpty || _descCtrl.text.isEmpty) {
      setState(() => _error = 'Judul dan deskripsi harus diisi');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.mlApi.predictTopicCategory(
        title: _titleCtrl.text,
        description: _descCtrl.text,
        methodology: _methodCtrl.text,
      );
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = BentoResponsive.isDesktop(context);

    final inputSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBentoPanel(
          title: 'Identifikasi Bidang Keilmuan',
          badgeLabel: 'SVM Classifier',
          child: Column(
            children: [
              _buildTextField(_titleCtrl, 'Judul Topik Skripsi', maxLines: 2),
              const SizedBox(height: 12),
              _buildTextField(_descCtrl, 'Deskripsi Topik', maxLines: 4),
              const SizedBox(height: 12),
              _buildTextField(_methodCtrl, 'Metodologi (Opsional)', maxLines: 3),
              const SizedBox(height: 8),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildPredictButton(_predict, _loading, label: 'Deteksi Kategori & Pembimbing'),
      ],
    );

    final resultSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) _buildErrorCard(_error!),
        if (_result != null) ...[
          _buildResultCard(
            icon: Icons.label_outline_rounded,
            color: AppColors.accent,
            title: _result!.predictedCategory,
            children: [
              _buildMetricRow(
                'Confidence',
                '${(_result!.confidence * 100).toStringAsFixed(1)}%',
              ),
              const SizedBox(height: 12),
              const Text(
                'Top 3 Kategori:',
                style: TextStyle(
                  color: AppColors.slate600,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 8),
              ...(_result!.top3Categories.map((cat) {
                final prob = (cat['probability'] as num).toDouble();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          cat['category'] as String,
                          style: const TextStyle(
                            color: AppColors.slate800,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: BentoProgressBar(
                          value: prob,
                          height: 7,
                          color: AppColors.accent,
                          backgroundColor: AppColors.slate100,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(prob * 100).toStringAsFixed(1)}%',
                        style: GoogleFonts.jetBrainsMono(
                          color: AppColors.slate700,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              })),
            ],
          ).animate().fadeIn(duration: 350.ms),
          const SizedBox(height: 14),
          if (_result!.recommendedLecturers.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.school_outlined, color: AppColors.accent, size: 19),
                      const SizedBox(width: 8),
                      Text(
                        'Dosen yang Direkomendasikan',
                        style: AppTheme.displayFont(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...(_result!.recommendedLecturers.map(
                    (lecturer) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline_rounded, color: AppColors.accent, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              lecturer,
                              style: const TextStyle(
                                color: AppColors.slate900,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
                ],
              ),
            ).animate().fadeIn(delay: 120.ms, duration: 300.ms),
        ] else
          _buildEmptyResultHint(
            title: 'Auto-Kategorisasi & Pencocokan Dosen',
            description:
                'Analisis kecocokan topik terhadap rumpun ilmu serta rekomendasi dosen pembimbing terkait.',
            icon: Icons.label_outline_rounded,
          ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            'Kategorisasi Bidang Topik (SVM)',
            'Auto-kategorisasi rumpun topik & rekomendasi dosen pembimbing',
            AppColors.accent,
            Icons.label_outline_rounded,
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 16),
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: inputSection),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: resultSection),
              ],
            )
          else ...[
            inputSection,
            const SizedBox(height: 16),
            resultSection,
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// SHARED LIGHT MODERN EDITORIAL BENTO HELPERS
// =============================================================================

Widget _buildBentoPanel({
  required String title,
  required String badgeLabel,
  required Widget child,
}) {
  return AppCard(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTheme.displayFont(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
              ),
            ),
            BentoPillBadge(
              label: badgeLabel,
              color: AppColors.accent,
              backgroundColor: AppColors.accentLight,
            ),
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

Widget _buildSectionHeader(
  String title,
  String subtitle,
  Color color,
  IconData icon,
) {
  return AppCard(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.displayFont(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.slate500,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildSlider(
  String label,
  double value,
  double min,
  double max,
  int divisions,
  ValueChanged<double> onChanged, {
  int decimals = 0,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.slate800,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Text(
                value.toStringAsFixed(decimals),
                style: GoogleFonts.jetBrainsMono(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppColors.primary,
            inactiveTrackColor: AppColors.slate200,
            thumbColor: AppColors.primary,
            overlayColor: AppColors.primary.withValues(alpha: 0.14),
            trackHeight: 4,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}

Widget _buildPredictButton(
  VoidCallback onPressed,
  bool loading, {
  String label = 'Prediksi Sekarang',
}) {
  return SizedBox(
    width: double.infinity,
    height: 48,
    child: ElevatedButton.icon(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
      icon: loading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                color: AppColors.white,
                strokeWidth: 2,
              ),
            )
          : const AppSvgIcon(AppIcons.stars, size: 18, color: AppColors.white),
      label: Text(
        loading ? 'Memproses...' : label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
  );
}

Widget _buildResultCard({
  required IconData icon,
  required Color color,
  required String title,
  required List<Widget> children,
}) {
  return AppCard(
    padding: const EdgeInsets.all(18),
    border: Border.all(color: color.withValues(alpha: 0.35), width: 1.3),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: AppTheme.displayFont(
                  color: AppColors.slate900,
                  fontWeight: FontWeight.w700,
                  fontSize: 16.5,
                ),
              ),
            ),
          ],
        ),
        const Divider(color: AppColors.border, height: 22),
        ...children,
      ],
    ),
  );
}

Widget _buildEmptyResultHint({
  required String title,
  required String description,
  required IconData icon,
}) {
  return AppCard(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 28),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTheme.displayFont(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: AppColors.slate900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.slate500,
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

Widget _buildMetricRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.slate500,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.jetBrainsMono(
              color: AppColors.slate900,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _buildErrorCard(String error) {
  return Container(
    padding: const EdgeInsets.all(14),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: AppColors.dangerLight,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            error,
            style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

Widget _buildTextField(
  TextEditingController controller,
  String label, {
  int maxLines = 1,
}) {
  return TextField(
    controller: controller,
    maxLines: maxLines,
    style: const TextStyle(color: AppColors.slate900, fontSize: 13.5),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.slate500, fontSize: 13),
      filled: true,
      fillColor: AppColors.slate50,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}
