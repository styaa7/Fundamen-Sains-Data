import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../app/config/env.dart';
import '../models/consultation_model.dart';
import '../models/thesis_progress_model.dart';
import '../models/topic_model.dart';

final mlApiServiceProvider = Provider<MlApiService>((ref) {
  final service = MlApiService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Service to communicate with the SkripsiFlow ML API (FastAPI backend).
///
/// Base URL defaults to localhost:8000 for development (or 10.0.2.2 for Android emulator).
/// Change [baseUrl] in production deployment.
class MlApiService {
  static String get _defaultBaseUrl {
    if (Env.mlApiUrl.isNotEmpty) return Env.mlApiUrl;
    if (kIsWeb) return 'http://localhost:8000';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  final String baseUrl;
  final http.Client _client;

  MlApiService({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = baseUrl ?? _defaultBaseUrl,
        _client = client ?? http.Client();

  // ===========================================================================
  // 1. LINEAR REGRESSION — Prediksi Waktu Penyelesaian
  // ===========================================================================

  /// Predict estimated days to complete thesis.
  Future<CompletionTimePrediction> predictCompletionTime({
    required int currentStageOrder,
    required double overallProgressPercentage,
    required int daysSinceStart,
    required int totalConsultations,
    required int totalRevisions,
    required double avgDaysPerStage,
  }) async {
    final response = await _post('/predict/completion-time', {
      'current_stage_order': currentStageOrder,
      'overall_progress_percentage': overallProgressPercentage.clamp(0.0, 100.0),
      'days_since_start': daysSinceStart,
      'total_consultations': totalConsultations,
      'total_revisions': totalRevisions,
      'avg_days_per_stage': avgDaysPerStage,
    });

    return CompletionTimePrediction.fromJson(response['data']);
  }

  // ===========================================================================
  // 2. LOGISTIC REGRESSION — Prediksi Risiko Keterlambatan
  // ===========================================================================

  /// Predict if student will complete thesis on time.
  Future<OntimeRiskPrediction> predictOntimeRisk({
    required int currentStageOrder,
    required double overallProgressPercentage,
    required int daysSinceStart,
    required double consultationFrequency,
    required int revisionCount,
    required double stageCompletionRate,
    double avgLecturerTurnaroundDays = 5.0,
  }) async {
    final response = await _post('/predict/ontime-risk', {
      'current_stage_order': currentStageOrder,
      'overall_progress_percentage': overallProgressPercentage.clamp(0.0, 100.0),
      'days_since_start': daysSinceStart,
      'consultation_frequency': consultationFrequency,
      'revision_count': revisionCount,
      'stage_completion_rate': stageCompletionRate,
      'avg_lecturer_turnaround_days': avgLecturerTurnaroundDays,
    });

    return OntimeRiskPrediction.fromJson(response['data']);
  }

  // ===========================================================================
  // 3. NAIVE BAYES — Pra-Evaluasi Kualitas Topik
  // ===========================================================================

  /// Predict topic quality (APPROVED/REVISION/REJECTED).
  Future<TopicQualityPrediction> predictTopicQuality({
    required String title,
    required String background,
    required String problemFormulation,
    required String methodology,
  }) async {
    final response = await _post('/predict/topic-quality', {
      'title': title,
      'background': background,
      'problem_formulation': problemFormulation,
      'methodology': methodology,
    });

    return TopicQualityPrediction.fromJson(response['data']);
  }

  // ===========================================================================
  // 4. SVM — Kategorisasi Bidang Topik
  // ===========================================================================

  /// Predict topic category and recommend lecturers.
  Future<TopicCategoryPrediction> predictTopicCategory({
    required String title,
    required String description,
    String? methodology,
  }) async {
    final response = await _post('/predict/topic-category', {
      'title': title,
      'description': description,
      'methodology': methodology ?? '',
    });

    return TopicCategoryPrediction.fromJson(response['data']);
  }

  // ===========================================================================
  // 5. GEMINI AI ADVISOR — Pra-Review & Saran Judul Akademik
  // ===========================================================================

  /// Evaluasi kualitatif & rekomendasi alternatif judul via Gemini API di ml_api.
  Future<AiTopicReview> reviewTopicWithAi({
    required String title,
    String background = '',
    String problemFormulation = '',
    String methodology = '',
    String description = '',
  }) async {
    final response = await _post('/ai/review-topic', {
      'title': title,
      'background': background,
      'problem_formulation': problemFormulation,
      'methodology': methodology,
      'description': description,
    });

    return AiTopicReview.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Rencana aksi mingguan berbasis konteks progres & risiko ML.
  Future<AiStudyPlan> generateStudyPlanWithAi({
    required String thesisTitle,
    required int currentStageOrder,
    required String currentStageName,
    required double overallProgressPercentage,
    required int estimatedDaysRemaining,
    required String riskLevel,
    required double ontimeProbability,
    required int totalConsultations,
  }) async {
    final response = await _post('/ai/study-plan', {
      'thesis_title': thesisTitle,
      'current_stage_order': currentStageOrder,
      'current_stage_name': currentStageName,
      'overall_progress_percentage': overallProgressPercentage.clamp(0.0, 100.0),
      'estimated_days_remaining': estimatedDaysRemaining,
      'risk_level': riskLevel,
      'ontime_probability': ontimeProbability,
      'total_consultations': totalConsultations,
    });

    return AiStudyPlan.fromJson(response['data'] as Map<String, dynamic>);
  }

  /// Draf agenda konsultasi (mahasiswa) atau ringkasan kesiapan bimbingan (dosen).
  Future<AiConsultationHelper> helpConsultationWithAi({
    required String mode,
    required String thesisTitle,
    required int currentStageOrder,
    required String currentStageName,
    required double progressPercentage,
    List<String> recentNotes = const [],
  }) async {
    final response = await _post('/ai/consultation-helper', {
      'mode': mode,
      'thesis_title': thesisTitle,
      'current_stage_order': currentStageOrder,
      'current_stage_name': currentStageName,
      'progress_percentage': progressPercentage.clamp(0.0, 100.0),
      'recent_notes': recentNotes,
    });

    return AiConsultationHelper.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  /// 1 tip harian kontekstual sesuai judul & tahap skripsi mahasiswa.
  Future<AiSmartTip> generateSmartTipWithAi({
    required String thesisTitle,
    required int stageOrder,
    required String stageName,
    required double progressPercentage,
    required int totalConsultations,
  }) async {
    final response = await _post('/ai/smart-tip', {
      'thesis_title': thesisTitle,
      'stage_order': stageOrder,
      'stage_name': stageName,
      'progress_percentage': progressPercentage.clamp(0.0, 100.0),
      'total_consultations': totalConsultations,
    });

    return AiSmartTip.fromJson(response['data'] as Map<String, dynamic>);
  }

  // ===========================================================================
  // 5. MODEL METRICS
  // ===========================================================================

  /// Get training metrics for all models.
  Future<Map<String, dynamic>> getModelMetrics() async {
    final response = await _get('/models/metrics');
    return response['data'] as Map<String, dynamic>;
  }

  // ===========================================================================
  // HTTP Helpers
  // ===========================================================================

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final uri = Uri.parse('$baseUrl$path');
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw _buildHttpException(path, response);
      }
    } catch (e) {
      if (e is MlApiException) rethrow;
      throw MlApiException('Connection error: $e');
    }
  }

  Future<Map<String, dynamic>> _get(String path) async {
    try {
      final uri = Uri.parse('$baseUrl$path');
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw _buildHttpException(path, response);
      }
    } catch (e) {
      if (e is MlApiException) rethrow;
      throw MlApiException('Connection error: $e');
    }
  }

  MlApiException _buildHttpException(String path, http.Response response) {
    if (response.statusCode == 404 && path.startsWith('/ai/')) {
      return MlApiException(
        'Endpoint $path belum tersedia di server ($baseUrl). Deploy ulang backend ml_api terbaru ke Render.',
        statusCode: 404,
      );
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['detail'] != null) {
        return MlApiException(
          decoded['detail'].toString(),
          statusCode: response.statusCode,
        );
      }
    } catch (_) {}
    return MlApiException(
      'API Error ${response.statusCode}: ${response.body}',
      statusCode: response.statusCode,
    );
  }

  Future<ThesisMlSummary> computeAndPredictThesisProgress({
    required Thesis thesis,
    required List<Consultation> consults,
    required List<TopicSubmission> topics,
  }) async {
    final completedConsults =
        consults.where((c) => c.status == ConsultationStatus.completed).length;
    final totalConsults =
        completedConsults > 0 ? completedConsults : consults.length;

    final revisionCount = topics.fold<int>(0, (sum, t) => sum + t.revisionCount);

    final reviewDurations = topics
        .where((t) => t.reviewedAt != null)
        .map((t) => t.reviewedAt!.difference(t.createdAt).inHours / 24.0)
        .where((d) => d >= 0)
        .toList();
    final avgTurnaroundDays = reviewDurations.isNotEmpty
        ? (reviewDurations.reduce((a, b) => a + b) / reviewDurations.length)
            .clamp(0.5, 21.0)
        : 3.0;

    DateTime? startDate = thesis.createdAt;
    if (startDate == null && thesis.stages.isNotEmpty) {
      final sortedStages = List<ThesisProgressStage>.from(thesis.stages)
        ..sort((a, b) => a.stageOrder.compareTo(b.stageOrder));
      startDate =
          sortedStages.first.startDate ?? sortedStages.first.completedDate;
    }
    startDate ??= DateTime.now();

    final rawDays = DateTime.now().difference(startDate).inDays.clamp(0, 3650);
    final daysForModel = rawDays < 7 ? 7 : rawDays;

    final currentStage = thesis.currentStageOrder.clamp(1, 8);
    final completedStages = (currentStage - 1).clamp(0, 7);
    const priorDaysPerStage = 20.0;
    final avgDaysPerStage =
        (rawDays + 4.0 * priorDaysPerStage) / (completedStages + 3.0);

    final consultationFrequency = (rawDays < 14 && totalConsults == 0)
        ? 1.5
        : (totalConsults / (daysForModel / 30.0)).clamp(0.0, 10.0);

    final expectedStage = ((rawDays / 18.75).floor() + 1).clamp(1, 8);
    final stageCompletionRate = (currentStage / expectedStage).clamp(0.25, 1.5);

    final results = await Future.wait([
      predictCompletionTime(
        currentStageOrder: currentStage,
        overallProgressPercentage: thesis.overallProgressPercentage,
        daysSinceStart: daysForModel,
        totalConsultations: totalConsults,
        totalRevisions: revisionCount,
        avgDaysPerStage: double.parse(avgDaysPerStage.toStringAsFixed(1)),
      ),
      predictOntimeRisk(
        currentStageOrder: currentStage,
        overallProgressPercentage: thesis.overallProgressPercentage,
        daysSinceStart: daysForModel,
        consultationFrequency:
            double.parse(consultationFrequency.toStringAsFixed(1)),
        revisionCount: revisionCount,
        stageCompletionRate:
            double.parse(stageCompletionRate.toStringAsFixed(2)),
        avgLecturerTurnaroundDays:
            double.parse(avgTurnaroundDays.toStringAsFixed(1)),
      ),
    ]);

    return ThesisMlSummary(
      completionPrediction: results[0] as CompletionTimePrediction,
      ontimePrediction: results[1] as OntimeRiskPrediction,
      totalConsultations: totalConsults,
      daysSinceStart: rawDays,
    );
  }

  void dispose() {
    _client.close();
  }
}

class ThesisMlSummary {
  final CompletionTimePrediction completionPrediction;
  final OntimeRiskPrediction ontimePrediction;
  final int totalConsultations;
  final int daysSinceStart;

  const ThesisMlSummary({
    required this.completionPrediction,
    required this.ontimePrediction,
    required this.totalConsultations,
    required this.daysSinceStart,
  });
}

// =============================================================================
// Response Models
// =============================================================================

class CompletionTimePrediction {
  final double predictedDays;
  final double predictedWeeks;
  final String model;

  CompletionTimePrediction({
    required this.predictedDays,
    required this.predictedWeeks,
    required this.model,
  });

  factory CompletionTimePrediction.fromJson(Map<String, dynamic> json) {
    return CompletionTimePrediction(
      predictedDays: (json['predicted_days_to_complete'] as num).toDouble(),
      predictedWeeks: (json['predicted_weeks'] as num).toDouble(),
      model: json['model'] as String,
    );
  }
}

class OntimeRiskPrediction {
  final String prediction;
  final double probabilityOnTime;
  final double probabilityLate;
  final String riskLevel;
  final String riskLabel;
  final String model;

  OntimeRiskPrediction({
    required this.prediction,
    required this.probabilityOnTime,
    required this.probabilityLate,
    required this.riskLevel,
    required this.riskLabel,
    required this.model,
  });

  factory OntimeRiskPrediction.fromJson(Map<String, dynamic> json) {
    return OntimeRiskPrediction(
      prediction: json['prediction'] as String,
      probabilityOnTime: (json['probability_on_time'] as num).toDouble(),
      probabilityLate: (json['probability_late'] as num).toDouble(),
      riskLevel: json['risk_level'] as String,
      riskLabel: json['risk_label'] as String,
      model: json['model'] as String,
    );
  }
}

class TopicQualityPrediction {
  final String predictedStatus;
  final String predictedLabel;
  final Map<String, double> probabilities;
  final String feedback;
  final bool isBorderline;
  final bool isSpamOrInvalid;
  final bool advisoryOnly;
  final String model;

  TopicQualityPrediction({
    required this.predictedStatus,
    required this.predictedLabel,
    required this.probabilities,
    required this.feedback,
    this.isBorderline = false,
    this.isSpamOrInvalid = false,
    this.advisoryOnly = true,
    required this.model,
  });

  factory TopicQualityPrediction.fromJson(Map<String, dynamic> json) {
    final probs = (json['probabilities'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    );
    return TopicQualityPrediction(
      predictedStatus: json['predicted_status'] as String,
      predictedLabel: json['predicted_label'] as String,
      probabilities: probs,
      feedback: json['feedback'] as String,
      isBorderline: json['is_borderline'] as bool? ?? false,
      isSpamOrInvalid: json['is_spam_or_invalid'] as bool? ?? false,
      advisoryOnly: json['advisory_only'] as bool? ?? true,
      model: json['model'] as String,
    );
  }

  /// Label status yang disesuaikan dengan sudut pandang Dosen/Reviewer vs Mahasiswa.
  String localizedLabel({required bool forLecturer}) {
    switch (predictedStatus.toUpperCase()) {
      case 'APPROVED':
        return forLecturer
            ? 'Memenuhi Standar (Layak Disetujui)'
            : 'Layak Diajukan (Approved)';
      case 'NEEDS_LECTURER_REVIEW':
        return forLecturer
            ? 'Perlu Evaluasi Lanjut (Borderline)'
            : 'Perlu Tinjauan Dosen (Borderline)';
      case 'REVISION':
        return forLecturer
            ? 'Disarankan Minta Revisi'
            : 'Saran Perbaikan (Advisory)';
      default:
        return forLecturer
            ? 'Konten Belum Memadai / Terlalu Singkat'
            : 'Input Belum Memadai';
    }
  }

  /// Catatan feedback yang disesuaikan dengan bahasa Dosen/Reviewer vs Mahasiswa.
  String localizedFeedback({required bool forLecturer}) {
    switch (predictedStatus.toUpperCase()) {
      case 'APPROVED':
        return forLecturer
            ? 'Struktur usulan topik mahasiswa (judul, latar belakang, rumusan masalah, dan metodologi) sudah lengkap serta siap dipertimbangkan untuk disetujui.'
            : 'Topik skripsi Anda sudah terstruktur dengan baik dan memenuhi standar dasar. Silakan ajukan atau tunggu evaluasi dosen pembimbing.';
      case 'NEEDS_LECTURER_REVIEW':
        return forLecturer
            ? 'Model mendeteksi istilah khusus/baru atau skor ambang batas (borderline). Disarankan meninjau langsung kebaruan dan kelayakan teknis usulan mahasiswa ini.'
            : 'Proposal Anda berada di ambang batas atau memuat istilah khusus/inovatif. Anda tetap dapat mengajukan topik ini agar ditinjau langsung oleh dosen, atau mempertajam rumusan masalah dan metode terlebih dahulu.';
      case 'REVISION':
        return forLecturer
            ? 'Disarankan meminta mahasiswa memperjelas urgensi pada latar belakang, mempertajam rumusan masalah, serta merinci metode dan teknik evaluasi.'
            : 'Saran perbaikan: pertajam urgensi di latar belakang, spesifikkan rumusan masalah, dan jelaskan metode serta teknik evaluasi sebelum direview dosen.';
      default:
        if (forLecturer) {
          return 'Input usulan mahasiswa belum memenuhi panjang/kualitas teks minimum. Disarankan meminta mahasiswa melengkapi usulan sebelum disetujui. ($feedback)';
        }
        return feedback;
    }
  }
}

class TopicCategoryPrediction {
  final String predictedCategory;
  final double confidence;
  final Map<String, double> probabilities;
  final List<Map<String, dynamic>> top3Categories;
  final List<String> recommendedLecturers;
  final String model;

  TopicCategoryPrediction({
    required this.predictedCategory,
    required this.confidence,
    required this.probabilities,
    required this.top3Categories,
    required this.recommendedLecturers,
    required this.model,
  });

  factory TopicCategoryPrediction.fromJson(Map<String, dynamic> json) {
    final probs = (json['probabilities'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    );
    final top3 = (json['top_3_categories'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final lecturers = (json['recommended_lecturers'] as List)
        .map((e) => e as String)
        .toList();

    return TopicCategoryPrediction(
      predictedCategory: json['predicted_category'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      probabilities: probs,
      top3Categories: top3,
      recommendedLecturers: lecturers,
      model: json['model'] as String,
    );
  }
}

class AiTopicReview {
  final String summary;
  final List<String> strengths;
  final List<String> improvements;
  final List<String> titleSuggestions;
  final String model;

  AiTopicReview({
    required this.summary,
    required this.strengths,
    required this.improvements,
    required this.titleSuggestions,
    required this.model,
  });

  factory AiTopicReview.fromJson(Map<String, dynamic> json) {
    return AiTopicReview(
      summary: (json['ringkasan'] as String? ?? '').trim(),
      strengths: _parseStringList(json['kelebihan']),
      improvements: _parseStringList(json['saran_perbaikan']),
      titleSuggestions: _parseStringList(json['alternatif_judul']),
      model: (json['model'] as String? ?? 'gemini-3.6-flash').trim(),
    );
  }
}

class AiStudyPlan {
  final String mainFocus;
  final List<String> weeklySteps;
  final String prepForConsultation;
  final String model;

  AiStudyPlan({
    required this.mainFocus,
    required this.weeklySteps,
    required this.prepForConsultation,
    required this.model,
  });

  factory AiStudyPlan.fromJson(Map<String, dynamic> json) {
    return AiStudyPlan(
      mainFocus: (json['fokus_utama'] as String? ?? '').trim(),
      weeklySteps: _parseStringList(json['langkah_minggu_ini']),
      prepForConsultation: (json['siapkan_untuk_bimbingan'] as String? ?? '').trim(),
      model: (json['model'] as String? ?? 'gemini-3.6-flash').trim(),
    );
  }
}

class AiConsultationHelper {
  final String mode;
  final String summary;
  final List<String> keyPoints;
  final String recommendation;
  final String model;

  AiConsultationHelper({
    required this.mode,
    required this.summary,
    required this.keyPoints,
    required this.recommendation,
    required this.model,
  });

  factory AiConsultationHelper.fromJson(Map<String, dynamic> json) {
    return AiConsultationHelper(
      mode: (json['mode'] as String? ?? 'student_agenda').trim(),
      summary: (json['ringkasan'] as String? ?? '').trim(),
      keyPoints: _parseStringList(json['poin_utama']),
      recommendation: (json['rekomendasi'] as String? ?? '').trim(),
      model: (json['model'] as String? ?? 'gemini-3.6-flash').trim(),
    );
  }
}

class AiSmartTip {
  final String tip;
  final String category;
  final String model;

  AiSmartTip({
    required this.tip,
    required this.category,
    required this.model,
  });

  factory AiSmartTip.fromJson(Map<String, dynamic> json) {
    return AiSmartTip(
      tip: (json['tip'] as String? ?? '').trim(),
      category: (json['kategori'] as String? ?? 'Bimbingan').trim(),
      model: (json['model'] as String? ?? 'gemini-3.6-flash').trim(),
    );
  }
}

List<String> _parseStringList(dynamic raw) {
  if (raw is! List) return const [];
  return raw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
}

// =============================================================================
// Custom Exception
// =============================================================================

class MlApiException implements Exception {
  final String message;
  final int? statusCode;

  MlApiException(this.message, {this.statusCode});

  @override
  String toString() => 'MlApiException: $message';
}
