import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/consultation_model.dart';
import '../../../../core/models/thesis_progress_model.dart';
import '../../../../core/models/topic_model.dart';
import '../../../../core/models/topic_change_request_model.dart';
import '../../../../core/services/ml_api_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_svg_icon.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../../core/widgets/calendar_sync_sheet.dart';
import '../../../../core/widgets/notification_bell_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class _StudentDashboardCache {
  TopicSubmission? latestTopic;
  Thesis? studentThesis;
  TopicChangeRequest? activeChangeRequest;
  bool hasApprovedTopic = false;
  List<Consultation> consultations = const [];
  List<Map<String, dynamic>> todos = const [];
  ThesisMlSummary? mlSummary;
}

class StudentDashboardScreen extends ConsumerStatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  ConsumerState<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState
    extends ConsumerState<StudentDashboardScreen> {
  static final Map<String, _StudentDashboardCache> _cacheByUserId = {};

  TopicSubmission? _latestTopic;
  Thesis? _studentThesis;
  TopicChangeRequest? _activeChangeRequest;
  List<Consultation> _consultations = [];
  bool _hasApprovedTopic = false;
  double _overallProgress = 0.0;
  int _currentStageOrder = 1;
  bool _isLoadingTopic = true;
  bool _hydratedFromCache = false;
  ThesisMlSummary? _mlSummary;
  bool _isLoadingMl = false;
  String? _aiTipText;
  String? _aiTipCategory;
  bool _isLoadingAiTip = false;
  SupabaseService? _supabaseService;
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _restoreFromCache();
    _loadLatestTopic();
    _setupRealtime();
  }

  void _restoreFromCache() {
    final userId = ref.read(authControllerProvider).userProfile?.id;
    if (userId == null) return;
    final cached = _cacheByUserId[userId];
    if (cached == null) return;

    _latestTopic = cached.latestTopic;
    _studentThesis = cached.studentThesis;
    _activeChangeRequest = cached.activeChangeRequest;
    _hasApprovedTopic = cached.hasApprovedTopic;
    _consultations = cached.consultations;
    _todoItems
      ..clear()
      ..addAll(cached.todos.map((item) => Map<String, dynamic>.from(item)));
    _mlSummary = cached.mlSummary;
    _isLoadingTopic = false;
    _hydratedFromCache = true;
    _syncStageWithThesisAndTopic();
  }

  void _setupRealtime() {
    final user = ref.read(authControllerProvider).userProfile;
    if (user == null) return;
    _supabaseService = ref.read(supabaseServiceProvider);
    _realtimeChannel = _supabaseService!.subscribeToTables(
      channelName: 'realtime-student-dashboard-${user.id}',
      tables: [
        'topic_submissions',
        'theses',
        'consultations',
        'topic_change_requests',
        'student_todos',
      ],
      onChange: () {
        if (mounted) _loadLatestTopic();
      },
    );
  }

  @override
  void dispose() {
    _supabaseService?.removeRealtimeChannel(_realtimeChannel);
    super.dispose();
  }

  Future<void> _loadLatestTopic() async {
    final auth = ref.read(authControllerProvider);
    final user = auth.userProfile;
    final service = ref.read(supabaseServiceProvider);

    try {
      final List<TopicSubmission> topics;
      Thesis? thesis;
      TopicChangeRequest? changeRequest;
      List<Consultation> consults = [];
      List<Map<String, dynamic>> todos = [];
      final userId = user?.id;
      if (userId != null) {
        final results = await Future.wait<dynamic>([
          service.fetchTopics(studentId: userId),
          service.fetchStudentThesis(userId),
          service.fetchActiveTopicChangeRequest(userId),
          service.fetchConsultations(studentId: userId),
          service.fetchStudentTodos(userId),
        ]);
        topics = results[0] as List<TopicSubmission>;
        thesis = results[1] as Thesis?;
        changeRequest = results[2] as TopicChangeRequest?;
        consults = results[3] as List<Consultation>;
        todos = results[4] as List<Map<String, dynamic>>;
      } else {
        topics = await service.fetchTopics(studentId: user?.id);
      }

      final hasApproved = topics.any((t) => t.status == TopicStatus.approved) ||
          (thesis != null);
      final mappedTodos = todos
          .map((t) => <String, dynamic>{
                'id': t['id'] as String,
                'title': t['title'] as String? ?? '',
                'subtitle':
                    t['subtitle'] as String? ?? 'Target pribadi mahasiswa',
                'isCompleted': t['is_completed'] as bool? ?? false,
              })
          .toList();

      if (userId != null) {
        final cacheEntry =
            _cacheByUserId.putIfAbsent(userId, _StudentDashboardCache.new);
        cacheEntry
          ..latestTopic = topics.isNotEmpty ? topics.first : null
          ..studentThesis = thesis
          ..activeChangeRequest = changeRequest
          ..hasApprovedTopic = hasApproved
          ..consultations = consults
          ..todos = mappedTodos.map((e) => Map<String, dynamic>.from(e)).toList();
      }

      if (mounted) {
        setState(() {
          _studentThesis = thesis;
          _activeChangeRequest = changeRequest;
          _hasApprovedTopic = hasApproved;
          _latestTopic = topics.isNotEmpty ? topics.first : null;
          _consultations = consults;
          _todoItems
            ..clear()
            ..addAll(mappedTodos);
          _isLoadingTopic = false;
          _syncStageWithThesisAndTopic();
        });
        if (thesis != null && thesis.overallProgressPercentage < 100.0) {
          _loadDashboardMlSummary(thesis, consults, topics);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingTopic = false;
        });
      }
    }
  }

  void _syncStageWithThesisAndTopic() {
    if (_studentThesis != null) {
      _overallProgress = _studentThesis!.overallProgressPercentage;
      _currentStageOrder = _studentThesis!.currentStageOrder;
      for (final st in _studentThesis!.stages) {
        if (st.stageOrder >= 1 && st.stageOrder <= _stages.length) {
          final idx = st.stageOrder - 1;
          switch (st.status) {
            case StageStatus.completed:
              _stages[idx]['status'] = 'COMPLETED';
              _stages[idx]['desc'] = st.studentNotes ??
                  'Tahap ini telah disetujui Dosen Pembimbing.';
              break;
            case StageStatus.inProgress:
              _stages[idx]['status'] = 'IN_PROGRESS';
              _stages[idx]['desc'] = st.studentNotes ??
                  'Sedang pengerjaan. Menunggu persetujuan dosen untuk lanjut.';
              break;
            case StageStatus.notStarted:
              _stages[idx]['status'] = 'NOT_STARTED';
              _stages[idx]['desc'] =
                  'Tahap terkunci hingga tahap sebelumnya disetujui dosen.';
              break;
          }
        }
      }
      _selectedStageIndex =
          (_currentStageOrder - 1).clamp(0, _stages.length - 1);
    } else if (_latestTopic != null) {
      switch (_latestTopic!.status) {
        case TopicStatus.approved:
          _overallProgress = 12.5;
          _currentStageOrder = 2;
          _stages[0]['status'] = 'COMPLETED';
          _stages[0]['desc'] = 'Topik disetujui Dosen Pembimbing.';
          _stages[1]['status'] = 'IN_PROGRESS';
          _stages[1]['desc'] =
              'Penyusunan proposal skripsi. Memerlukan persetujuan dosen untuk lanjut ke Sempro.';
          for (int i = 2; i < _stages.length; i++) {
            _stages[i]['status'] = 'NOT_STARTED';
            _stages[i]['desc'] = 'Terkunci hingga tahap sebelumnya disetujui.';
          }
          _selectedStageIndex = 1;
          break;
        case TopicStatus.submitted:
        case TopicStatus.underReview:
        case TopicStatus.revision:
          _overallProgress = 0.0;
          _currentStageOrder = 1;
          _stages[0]['status'] = 'IN_PROGRESS';
          _stages[0]['desc'] =
              'Pengajuan topik sedang dalam proses review dosen.';
          for (int i = 1; i < _stages.length; i++) {
            _stages[i]['status'] = 'NOT_STARTED';
            _stages[i]['desc'] = 'Terkunci hingga usulan topik disetujui.';
          }
          _selectedStageIndex = 0;
          break;
        case TopicStatus.draft:
        case TopicStatus.rejected:
        case TopicStatus.cancelled:
          _overallProgress = 0.0;
          _currentStageOrder = 1;
          _stages[0]['status'] = 'NOT_STARTED';
          _stages[0]['desc'] = _latestTopic!.status == TopicStatus.draft
              ? 'Draf topik tersimpan, silakan kirim pengajuan.'
              : (_latestTopic!.status == TopicStatus.cancelled
                  ? 'Topik sebelumnya dibatalkan / diganti. Silakan ajukan topik baru.'
                  : 'Topik ditolak, silakan ajukan topik baru.');
          for (int i = 1; i < _stages.length; i++) {
            _stages[i]['status'] = 'NOT_STARTED';
            _stages[i]['desc'] = 'Terkunci hingga usulan topik disetujui.';
          }
          _selectedStageIndex = 0;
          break;
      }
    } else {
      _overallProgress = 0.0;
      _currentStageOrder = 1;
      for (int i = 0; i < _stages.length; i++) {
        _stages[i]['status'] = 'NOT_STARTED';
        _stages[i]['desc'] = i == 0
            ? 'Belum ada pengajuan usulan topik.'
            : 'Terkunci hingga topik disetujui.';
      }
      _selectedStageIndex = 0;
    }
  }

  // Interactive To-Do items state (stored in session)
  final List<Map<String, dynamic>> _todoItems = [];

  // Daily tips
  final List<String> _tips = [
    '💡 Catat poin revisi secara spesifik dalam 24 jam setelah bimbingan agar konteks tetap segar.',
    '🎯 Simpan backup naskah skripsi secara berkala di cloud dan local storage.',
    '⚡ Buat daftar pertanyaan spesifik sebelum sesi bimbingan agar konsultasi lebih terarah dan efisien.',
    '📚 Pastikan referensi jurnal utama berumur kurang dari 5 tahun terakhir untuk memperkuat bab 2.',
  ];
  int _currentTipIndex = 0;

  // Selected stage preview in hero card
  int _selectedStageIndex = 0; // 0-indexed (Tahap 1)

  final List<Map<String, dynamic>> _stages = [
    {
      'order': 1,
      'name': 'Pengajuan Topik',
      'status': 'NOT_STARTED',
      'desc': 'Belum ada pengajuan usulan topik.'
    },
    {
      'order': 2,
      'name': 'Proposal Skripsi',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga usulan topik disetujui.'
    },
    {
      'order': 3,
      'name': 'Seminar Proposal',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga proposal disetujui.'
    },
    {
      'order': 4,
      'name': 'Pengumpulan Data',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga seminar proposal lulus.'
    },
    {
      'order': 5,
      'name': 'Analisis Data',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga pengumpulan data selesai.'
    },
    {
      'order': 6,
      'name': 'Penyusunan Naskah',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga analisis data selesai.'
    },
    {
      'order': 7,
      'name': 'Seminar Hasil',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga naskah skripsi disetujui.'
    },
    {
      'order': 8,
      'name': 'Sidang Akhir',
      'status': 'NOT_STARTED',
      'desc': 'Terkunci hingga seminar hasil selesai.'
    },
  ];

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  void _showRequestTopicChangeModal() {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    final currentTitle = _latestTopic?.title ??
        _studentThesis?.title ??
        'Topik Skripsi Saat Ini';
    final lecturerName = _latestTopic?.lecturerName ?? 'Dosen Pembimbing';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.slate300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.warningLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.swap_horiz_rounded,
                            color: AppColors.warning, size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Permohonan Pergantian Topik',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.slate900),
                            ),
                            Text(
                              'Ajukan permohonan ke dosen untuk ganti judul',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.slate500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Current Topic Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.slate50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Topik Skripsi Saat Ini (Disetujui):',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.slate500),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentTitle,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.slate900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Dosen Pembimbing: $lecturerName',
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Alasan Mengapa Ganti Topik *',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate800),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: reasonController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText:
                          'Jelaskan secara rinci alasan dan kendala mengapa Anda ingin mengganti topik skripsi ini (misal: keterbatasan data, perubahan metodologi, dll)...',
                      hintStyle: const TextStyle(
                          fontSize: 12, color: AppColors.slate400),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Alasan ganti topik wajib diisi';
                      }
                      if (val.trim().length < 15) {
                        return 'Alasan harus diisi minimal 15 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          size: 14, color: AppColors.slate500),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Setelah disetujui dosen, fitur pengajuan topik baru akan aktif kembali.',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.slate500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed:
                            isSubmitting ? null : () => Navigator.pop(ctx),
                        child: const Text('Batal',
                            style: TextStyle(color: AppColors.slate500)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (formKey.currentState?.validate() ?? false) {
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    final auth =
                                        ref.read(authControllerProvider);
                                    final user = auth.userProfile;
                                    final service =
                                        ref.read(supabaseServiceProvider);

                                    final lecturerId =
                                        _latestTopic?.lecturerId ??
                                            _studentThesis?.lecturerId ??
                                            '';

                                    await service.submitTopicChangeRequest(
                                      studentId: user?.id ?? '',
                                      lecturerId: lecturerId,
                                      reason: reasonController.text.trim(),
                                      thesisId: _studentThesis?.id,
                                      currentTopicId: _latestTopic?.id,
                                    );

                                    if (context.mounted) {
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: const Row(
                                            children: [
                                              Icon(Icons.check_circle_rounded,
                                                  color: AppColors.white,
                                                  size: 18),
                                              SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                    'Permohonan pergantian topik berhasil dikirim ke dosen!'),
                                              ),
                                            ],
                                          ),
                                          backgroundColor: AppColors.success,
                                          behavior: SnackBarBehavior.floating,
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10)),
                                        ),
                                      );
                                      _loadLatestTopic();
                                    }
                                  } catch (e) {
                                    setModalState(() => isSubmitting = false);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Gagal mengirim permohonan: $e'),
                                          backgroundColor: AppColors.danger,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                }
                              },
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    color: AppColors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.send_rounded, size: 16),
                        label: Text(
                            isSubmitting ? 'Mengirim...' : 'Kirim Permohonan'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddTodoDialog() {
    final textController = TextEditingController();
    final noteController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.slate300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.add_task_rounded,
                      color: AppColors.primary, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'Tambah Catatan / Target Skripsi',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Judul Tugas / Rencana',
                  hintText: 'Misal: Revisi analisis Bab 4.2',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  labelText: 'Catatan Tambahan (Opsional)',
                  hintText: 'Misal: Konfirmasi ke Pak Budi hari Senin',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal',
                        style: TextStyle(color: AppColors.slate500)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    onPressed: () async {
                      final title = textController.text.trim();
                      if (title.isEmpty) return;
                      final subtitle = noteController.text.trim();
                      final user = ref.read(authControllerProvider).userProfile;
                      final service = ref.read(supabaseServiceProvider);

                      Map<String, dynamic> created;
                      try {
                        if (user != null) {
                          created = await service.createStudentTodo(
                            studentId: user.id,
                            title: title,
                            subtitle: subtitle,
                          );
                        } else {
                          created = {
                            'id': DateTime.now()
                                .millisecondsSinceEpoch
                                .toString(),
                            'title': title,
                            'subtitle': subtitle.isNotEmpty
                                ? subtitle
                                : 'Target pribadi mahasiswa',
                            'is_completed': false,
                          };
                        }
                      } catch (_) {
                        created = {
                          'id':
                              DateTime.now().millisecondsSinceEpoch.toString(),
                          'title': title,
                          'subtitle': subtitle.isNotEmpty
                              ? subtitle
                              : 'Target pribadi mahasiswa',
                          'is_completed': false,
                        };
                      }

                      if (!mounted) return;
                      setState(() {
                        _todoItems.insert(0, {
                          'id': created['id'] as String,
                          'title': created['title'] as String? ?? title,
                          'subtitle': created['subtitle'] as String? ??
                              'Target pribadi mahasiswa',
                          'isCompleted':
                              created['is_completed'] as bool? ?? false,
                        });
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  color: AppColors.white, size: 18),
                              SizedBox(width: 8),
                              Text('Target baru berhasil disimpan! 🚀'),
                            ],
                          ),
                          backgroundColor: AppColors.primary,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Simpan Target'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStageDetailModal(Map<String, dynamic> stage) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.slate300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '#${stage['order']}',
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stage['name'],
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900),
                      ),
                      Text(
                        'Tahapan ${stage['order']} dari 8 Skripsi',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.slate500),
                      ),
                    ],
                  ),
                ),
                StatusBadge.fromStatus(stage['status']),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.slate50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      stage['desc'] ?? '-',
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.slate700, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 16, color: AppColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Persetujuan Dosen: Roadmap hanya dapat dilanjutkan setelah diverifikasi & disetujui oleh Dosen Pembimbing Anda.',
                      style: TextStyle(
                          fontSize: 11, color: Color(0xFF1E40AF), height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/student/progress');
                },
                icon: const Icon(Icons.timeline_rounded, size: 18),
                label: const Text('Buka Monitoring Roadmap Lengkap',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleRefresh() async {
    HapticFeedback.lightImpact();
    await Future.wait([
      _loadLatestTopic(),
      Future.delayed(const Duration(milliseconds: 700)),
    ]);
    if (mounted) {
      AppSnackBar.info(
        context,
        'Data dashboard berhasil diperbarui.',
        icon: Icons.sync_rounded,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).userProfile;
    final completedCount =
        _todoItems.where((i) => i['isCompleted'] == true).length;
    final totalCount = _todoItems.length;
    final isDesktop = BentoResponsive.isDesktop(context);

    final topicActionRoute = _hasApprovedTopic || _latestTopic != null
        ? '/student/topic'
        : '/student/topic/new';

    return BentoShell(
      activeRoute: '/student/dashboard',
      title: '${_getGreeting()}, ${user?.fullName ?? 'Mahasiswa'}',
      subtitle: user?.studyProgram ?? 'Mahasiswa Skripsi',
      titleBadge: BentoPillBadge(
        label: user?.faculty ?? 'Akademik',
        color: AppColors.primary,
        backgroundColor: AppColors.primaryLight,
      ),
      onRefresh: _handleRefresh,
      mobileAppBarTitle: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  (user?.fullName.isNotEmpty ?? false)
                      ? user!.fullName[0].toUpperCase()
                      : 'M',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Positioned(
                bottom: -1,
                right: -1,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.slate500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  user?.fullName ?? 'Mahasiswa Skripsi',
                  style: AppTheme.displayFont(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        const NotificationBellButton(
          routePath: '/student/notifications',
          iconColor: AppColors.slate700,
        ),
        ElevatedButton.icon(
          onPressed: () async {
            await context.push('/student/topic/new');
            _loadLatestTopic();
          },
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Ajukan Topik'),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            textStyle:
                const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
      mobileActions: [
        const NotificationBellButton(
          routePath: '/student/notifications',
          iconColor: AppColors.slate700,
        ),
        IconButton(
          tooltip: 'Profil Saya',
          icon: const Icon(Icons.person_outline_rounded,
              color: AppColors.slate700),
          onPressed: () => context.push('/student/profile'),
        ),
        const SizedBox(width: 4),
      ],
      child: isDesktop
          ? _buildDesktopBentoLayout(
              completedCount: completedCount,
              totalCount: totalCount,
              topicActionRoute: topicActionRoute,
            )
          : _buildMobileBentoLayout(
              completedCount: completedCount,
              totalCount: totalCount,
              topicActionRoute: topicActionRoute,
            ),
    );
  }

  Widget _buildDesktopBentoLayout({
    required int completedCount,
    required int totalCount,
    required String topicActionRoute,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row 1: Hero Roadmap (7 cols) + AI Analytics Summary (5 cols)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 7,
                child: _hydratedFromCache
                    ? _buildHeroProgressCard()
                    : _buildHeroProgressCard()
                        .animate()
                        .fadeIn(duration: 180.ms),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 5,
                child: _hydratedFromCache
                    ? _buildDesktopAiAnalyticsBentoCard()
                    : _buildDesktopAiAnalyticsBentoCard()
                        .animate()
                        .fadeIn(delay: 40.ms, duration: 180.ms),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Row 2: Bimbingan Terdekat (4 cols) + Akses Cepat (4 cols) + Topik Skripsi (4 cols)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(
                      title: 'Bimbingan Terdekat',
                      actionText: 'Semua',
                      onActionTap: () => context.go('/student/consultation'),
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: _buildUpcomingConsultationCard()),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(title: 'Akses Cepat'),
                    const SizedBox(height: 10),
                    Expanded(
                        child: _buildQuickActionsGrid(isCompactGrid: true)),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(
                      title: _hasApprovedTopic
                          ? 'Topik Skripsi Aktif'
                          : 'Topik Skripsi',
                      actionText: _latestTopic == null ? '+ Ajukan' : 'Detail',
                      onActionTap: () async {
                        await context.push(topicActionRoute);
                        _loadLatestTopic();
                      },
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: _buildThesisTopicCard()),
                  ],
                ),
              ),
            ],
          ),
        )
            .animate()
            .fadeIn(
              delay: _hydratedFromCache ? 0.ms : 60.ms,
              duration: _hydratedFromCache ? 0.ms : 180.ms,
            ),
        const SizedBox(height: 20),

        // Row 3: Target & Catatan Mandiri (7 cols) + Smart Tips (5 cols)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(
                      title: 'Target & Catatan Mandiri',
                      subtitle: '$completedCount dari $totalCount selesai',
                      actionText: '+ Tambah',
                      onActionTap: _showAddTodoDialog,
                    ),
                    const SizedBox(height: 10),
                    Expanded(child: _buildInteractiveTodoList()),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(title: 'Smart Tips Skripsi'),
                    const SizedBox(height: 10),
                    Expanded(child: _buildSmartTipCard()),
                  ],
                ),
              ),
            ],
          ),
        )
            .animate()
            .fadeIn(
              delay: _hydratedFromCache ? 0.ms : 90.ms,
              duration: _hydratedFromCache ? 0.ms : 180.ms,
            ),
      ],
    );
  }

  Widget _buildMobileBentoLayout({
    required int completedCount,
    required int totalCount,
    required String topicActionRoute,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _hydratedFromCache
            ? _buildHeroProgressCard()
            : _buildHeroProgressCard().animate().fadeIn(duration: 180.ms),
        if (_mlSummary != null) ...[
          const SizedBox(height: 12),
          _hydratedFromCache
              ? _buildMobileMlMiniRow(_mlSummary!)
              : _buildMobileMlMiniRow(_mlSummary!)
                  .animate()
                  .fadeIn(delay: 40.ms, duration: 180.ms),
        ],
        const SizedBox(height: 14),
        _hydratedFromCache
            ? _buildStatsRow()
            : _buildStatsRow().animate().fadeIn(delay: 60.ms, duration: 180.ms),
        const SizedBox(height: 18),
        _buildSectionHeader(title: 'Akses Cepat'),
        const SizedBox(height: 10),
        _buildQuickActionsGrid(),
        const SizedBox(height: 18),
        _buildSectionHeader(
          title: 'Bimbingan Terdekat',
          actionText: 'Lihat Semua',
          onActionTap: () => context.go('/student/consultation'),
        ),
        const SizedBox(height: 10),
        _buildUpcomingConsultationCard(),
        const SizedBox(height: 18),
        _buildSectionHeader(
          title: 'Target & Catatan Skripsi',
          subtitle: '$completedCount dari $totalCount selesai',
          actionText: '+ Tambah',
          onActionTap: _showAddTodoDialog,
        ),
        const SizedBox(height: 10),
        _buildInteractiveTodoList(),
        const SizedBox(height: 18),
        _buildSectionHeader(
          title: _hasApprovedTopic
              ? 'Topik Skripsi Aktif (Disetujui)'
              : (_latestTopic == null
                  ? 'Pengajuan Topik Skripsi'
                  : 'Topik Skripsi'),
          actionText: _hasApprovedTopic
              ? 'Semua Topik'
              : (_latestTopic == null ? '+ Ajukan Baru' : 'Semua Topik'),
          onActionTap: () async {
            await context.push(topicActionRoute);
            _loadLatestTopic();
          },
        ),
        const SizedBox(height: 10),
        _buildThesisTopicCard(),
        const SizedBox(height: 18),
        _buildSmartTipCard(),
        const SizedBox(height: 16),
      ],
    );
  }

  Future<void> _loadDashboardMlSummary(
    Thesis thesis,
    List<Consultation> consults,
    List<TopicSubmission> topics,
  ) async {
    if (_isLoadingMl) return;
    setState(() => _isLoadingMl = true);
    try {
      final summary = await ref
          .read(mlApiServiceProvider)
          .computeAndPredictThesisProgress(
            thesis: thesis,
            consults: consults,
            topics: topics,
          );
      final userId = ref.read(authControllerProvider).userProfile?.id;
      if (userId != null) {
        _cacheByUserId.putIfAbsent(userId, _StudentDashboardCache.new)
            .mlSummary = summary;
      }
      if (mounted) {
        setState(() {
          _mlSummary = summary;
          _isLoadingMl = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingMl = false);
      }
    }
  }

  Widget _buildMobileMlMiniRow(ThesisMlSummary ml) {
    final estDays = ml.completionPrediction.predictedDays.round();
    final onTimePct = (ml.ontimePrediction.probabilityOnTime * 100).round();
    final riskLevel = ml.ontimePrediction.riskLevel;
    final riskColor = riskLevel == 'HIGH'
        ? AppColors.danger
        : (riskLevel == 'MEDIUM' ? AppColors.warning : AppColors.success);
    final riskBg = riskLevel == 'HIGH'
        ? AppColors.dangerLight
        : (riskLevel == 'MEDIUM'
            ? AppColors.warningLight
            : AppColors.successLight);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: BentoKpiCard(
              label: 'Estimasi Selesai',
              value: '$estDays Hari',
              caption: '~${(estDays / 30.0).toStringAsFixed(1)} bln lagi',
              icon: Icons.schedule_rounded,
              accentColor: AppColors.primary,
              accentBackground: AppColors.primaryLight,
              onTap: () => context.go('/analytics'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BentoKpiCard(
              label: 'Tepat Waktu',
              value: '$onTimePct%',
              caption: ml.ontimePrediction.riskLabel,
              icon: Icons.verified_outlined,
              accentColor: riskColor,
              accentBackground: riskBg,
              onTap: () => context.go('/analytics'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopAiAnalyticsBentoCard() {
    final consultationCount = _consultations.length;
    final revisionCount = _latestTopic?.revisionCount ?? 0;
    final ml = _mlSummary;
    final estDays = ml?.completionPrediction.predictedDays.round();
    final onTimePct = ml != null
        ? (ml.ontimePrediction.probabilityOnTime * 100).round()
        : null;
    final riskLevel = ml?.ontimePrediction.riskLevel;
    final riskColor = riskLevel == 'HIGH'
        ? AppColors.danger
        : (riskLevel == 'MEDIUM' ? AppColors.warning : AppColors.success);
    final riskBg = riskLevel == 'HIGH'
        ? AppColors.dangerLight
        : (riskLevel == 'MEDIUM'
            ? AppColors.warningLight
            : AppColors.successLight);

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const AppSvgIcon(
                  AppIcons.stars,
                  color: AppColors.accent,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Progress Analytics',
                      style: AppTheme.displayFont(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900,
                      ),
                    ),
                    const Text(
                      'Kalibrasi prediksi kelulusan 4–6 bln',
                      style:
                          TextStyle(fontSize: 11.5, color: AppColors.slate500),
                    ),
                  ],
                ),
              ),
              if (ml != null)
                BentoPillBadge(
                  label: ml.ontimePrediction.riskLabel,
                  color: riskColor,
                  backgroundColor: riskBg,
                )
              else
                BentoPillBadge(
                  label: _isLoadingMl ? 'Menghitung...' : 'Tahap $_currentStageOrder/8',
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ml != null ? 'ESTIMASI SELESAI' : 'AKTIVITAS BIMBINGAN',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: AppColors.slate500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (estDays != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            BentoCountUpText(
                              value: estDays.toDouble(),
                              decimals: 0,
                              suffix: ' Hari',
                              style: AppTheme.displayFont(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.slate900,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '(~${(estDays / 30.0).toStringAsFixed(1)} bln)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.slate500,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          '$consultationCount Sesi',
                          style: AppTheme.displayFont(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(width: 1, height: 34, color: AppColors.border),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ml != null ? 'PELUANG TEPAT WAKTU' : 'CATATAN REVISI',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: AppColors.slate500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (onTimePct != null)
                        BentoCountUpText(
                          value: onTimePct.toDouble(),
                          decimals: 0,
                          suffix: '%',
                          style: AppTheme.displayFont(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: riskColor,
                          ),
                        )
                      else
                        Text(
                          '$revisionCount Catatan',
                          style: AppTheme.displayFont(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  ml != null
                      ? '$consultationCount sesi • Durasi berjalan: ${ml.daysSinceStart} hari'
                      : 'Lihat estimasi hari & risiko terlambat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => context.go('/analytics'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                label: const Text(
                  'Buka ML Analytics',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===================== WIDGET BUILDERS =====================

  Widget _buildSectionHeader({
    required String title,
    String? subtitle,
    String? actionText,
    VoidCallback? onActionTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.slate200,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate700),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionText != null && onActionTap != null) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: onActionTap,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                actionText,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // 1. HERO PROGRESS CARD (Modern Editorial Bento)
  Widget _buildHeroProgressCard() {
    final activeStage = _stages[_selectedStageIndex];
    final thesisTitle = _studentThesis?.title ?? _latestTopic?.title;

    return AppCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppSvgIcon(
                AppIcons.route,
                color: AppColors.primary,
                size: 17,
              ),
              const SizedBox(width: 6),
              const Text(
                'ROADMAP SKRIPSI ANDA',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              BentoPillBadge(
                label: _overallProgress >= 100.0
                    ? 'Selesai 8/8'
                    : 'Tahap $_currentStageOrder dari 8',
                color: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
              ),
            ],
          ),
          if (thesisTitle != null && thesisTitle.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              thesisTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.displayFont(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.slate900,
                height: 1.25,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              BentoCountUpText(
                value: _overallProgress,
                decimals: 1,
                suffix: '%',
                style: AppTheme.displayFont(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Aktif: ${activeStage['name']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BentoProgressBar(
            value: _overallProgress / 100.0,
            height: 8,
            color: AppColors.primary,
            backgroundColor: AppColors.slate100,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(_stages.length, (idx) {
              final st = _stages[idx];
              final isDone = st['status'] == 'COMPLETED';
              final isInProgress = st['status'] == 'IN_PROGRESS';
              final isSelected = _selectedStageIndex == idx;

              final Color bg = isDone
                  ? AppColors.primary
                  : (isInProgress
                      ? AppColors.primaryLight
                      : AppColors.slate100);
              final Color borderCol = isSelected
                  ? AppColors.primary
                  : (isInProgress ? AppColors.primary : AppColors.border);

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedStageIndex = idx);
                  _showStageDetailModal(st);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: isSelected ? 34 : 30,
                  height: isSelected ? 34 : 30,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: borderCol,
                      width: isSelected || isInProgress ? 1.8 : 1,
                    ),
                  ),
                  child: Center(
                    child: isDone
                        ? const Icon(Icons.check_rounded,
                            size: 15, color: AppColors.white)
                        : Text(
                            '${idx + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isInProgress
                                  ? AppColors.primary
                                  : AppColors.slate500,
                            ),
                          ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                AppSvgIcon(
                  _overallProgress >= 100.0
                      ? AppIcons.flagCheckered
                      : AppIcons.flag,
                  size: 15,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tahap #${activeStage['order']}: ${activeStage['name']}',
                    style: const TextStyle(
                      color: AppColors.slate800,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () => context.go('/student/progress'),
                  borderRadius: BorderRadius.circular(6),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      children: [
                        Text(
                          'Detail Roadmap',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 3),
                        Icon(Icons.arrow_forward_rounded,
                            color: AppColors.primary, size: 13),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 2. STATS PILLS ROW
  Widget _buildStatsRow() {
    final consultationCount = _consultations.length;
    final revisionCount = _latestTopic?.revisionCount ?? 0;
    final stageText = _studentThesis != null
        ? 'Tahap $_currentStageOrder/8'
        : (_hasApprovedTopic
            ? 'Tahap 2/8'
            : (_latestTopic != null ? 'Tahap 1/8' : 'Tahap 0/8'));

    return Row(
      children: [
        Expanded(
          child: _buildMetricTile(
            label: 'Konsultasi',
            value: '$consultationCount Sesi',
            icon: Icons.event_available_rounded,
            svgIcon: AppIcons.calendarCheck,
            color: AppColors.primary,
            onTap: () => context.push('/student/consultation'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            label: 'Revisi Selesai',
            value: '$revisionCount Catatan',
            icon: Icons.task_alt_rounded,
            color: AppColors.success,
            onTap: () => context.push('/student/consultation'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricTile(
            label: 'Progres Skripsi',
            value: stageText,
            icon: Icons.flag_outlined,
            svgIcon: _overallProgress >= 100.0
                ? AppIcons.flagCheckered
                : AppIcons.flag,
            color: AppColors.accent,
            onTap: () => context.push('/student/progress'),
          ),
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    String? svgIcon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: svgIcon != null
                    ? AppSvgIcon(svgIcon, color: color, size: 14)
                    : Icon(icon, color: color, size: 14),
              ),
              const Spacer(),
              const Icon(Icons.chevron_right_rounded,
                  size: 14, color: AppColors.slate400),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.slate900,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
                fontSize: 10,
                color: AppColors.slate500,
                fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // 3. QUICK ACTIONS ROW / 2x2 BENTO GRID
  Widget _buildQuickActionsGrid({bool isCompactGrid = false}) {
    final actions = [
      {
        'title': 'Topik',
        'shortTitle': 'Topik',
        'icon': Icons.description_outlined,
        'color': AppColors.primary,
        'bg': AppColors.primaryLight,
        'route': (_hasApprovedTopic || _latestTopic != null)
            ? '/student/topic'
            : '/student/topic/new',
      },
      {
        'title': 'Jadwal',
        'shortTitle': 'Jadwal',
        'icon': Icons.calendar_month_rounded,
        'svgIcon': AppIcons.calendarCheck,
        'color': AppColors.info,
        'bg': AppColors.infoLight,
        'route': '/student/consultation',
      },
      {
        'title': 'Booking',
        'shortTitle': 'Booking',
        'icon': Icons.add_circle_outline_rounded,
        'color': AppColors.warning,
        'bg': AppColors.warningLight,
        'route': '/student/consultation/book',
      },
      {
        'title': 'Roadmap',
        'shortTitle': 'Roadmap',
        'icon': Icons.route_rounded,
        'svgIcon': AppIcons.route,
        'color': AppColors.primaryDark,
        'bg': AppColors.primaryLight,
        'route': '/student/progress',
      },
      {
        'title': 'ML Lab',
        'shortTitle': 'AI Lab',
        'icon': Icons.auto_graph_rounded,
        'svgIcon': AppIcons.stars,
        'color': AppColors.accent,
        'bg': AppColors.accentLight,
        'route': '/analytics',
      },
    ];

    if (isCompactGrid) {
      final desktopActions =
          actions.where((a) => a['shortTitle'] != 'Jadwal').toList();

      Widget buildTile(Map<String, Object> a) {
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            context.push(a['route'] as String);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: a['bg'] as Color,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: (a['svgIcon'] as String?) != null
                      ? AppSvgIcon(
                          a['svgIcon'] as String,
                          color: a['color'] as Color,
                          size: 16,
                        )
                      : Icon(
                          a['icon'] as IconData,
                          color: a['color'] as Color,
                          size: 16,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    a['title'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Expanded(child: buildTile(desktopActions[0])),
                const SizedBox(width: 10),
                Expanded(child: buildTile(desktopActions[1])),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: buildTile(desktopActions[2])),
                const SizedBox(width: 10),
                Expanded(child: buildTile(desktopActions[3])),
              ],
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: actions.map((a) {
          return Expanded(
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                context.push(a['route'] as String);
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: a['bg'] as Color,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: (a['svgIcon'] as String?) != null
                            ? AppSvgIcon(
                                a['svgIcon'] as String,
                                color: a['color'] as Color,
                                size: 21,
                              )
                            : Icon(
                                a['icon'] as IconData,
                                color: a['color'] as Color,
                                size: 21,
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      a['shortTitle'] as String,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.slate800,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // 4. UPCOMING CONSULTATION CARD
  Widget _buildUpcomingConsultationCard() {
    final upcomingList = _consultations
        .where((c) =>
            c.status == ConsultationStatus.confirmed ||
            c.status == ConsultationStatus.requested)
        .toList();

    if (upcomingList.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.slate100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.event_busy_rounded,
                        color: AppColors.slate400, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum Ada Jadwal Bimbingan',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate800),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Jadwalkan sesi bimbingan dengan dosen pembimbing Anda.',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.slate500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: () => context.push('/student/consultation/book'),
                icon: const AppSvgIcon(
                  AppIcons.calendarCheck,
                  size: 16,
                  color: AppColors.white,
                ),
                label: const Text('Jadwalkan Bimbingan Baru',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      );
    }

    final upcoming = upcomingList.first;
    final dateStr = AppDateFormat.formatFull(upcoming.scheduledStart);
    final timeStr =
        '${AppDateFormat.formatTime(upcoming.scheduledStart)} - ${AppDateFormat.formatTime(upcoming.scheduledEnd)} WIB';
    final lecturerName = upcoming.lecturerName?.isNotEmpty == true
        ? upcoming.lecturerName!
        : 'Dosen Pembimbing';

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: AppSvgIcon(
                    AppIcons.user,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lecturerName,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Dosen Pembimbing Utama',
                      style: TextStyle(fontSize: 11, color: AppColors.slate500),
                    ),
                  ],
                ),
              ),
              StatusBadge.fromStatus(upcoming.status.name),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.slate50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppSvgIcon(
                      AppIcons.calendarCheck,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dateStr,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 14, color: AppColors.slate500),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        timeStr,
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate700),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.article_outlined,
                        size: 14, color: AppColors.slate500),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Agenda: ${upcoming.agenda.isNotEmpty ? upcoming.agenda : 'Konsultasi Bimbingan'}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.slate700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Interactive Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.slate700,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => context.push('/student/consultation'),
                  icon: const AppSvgIcon(
                    AppIcons.calendarCheck,
                    size: 15,
                    color: AppColors.slate700,
                  ),
                  label: const Text('Detail Jadwal',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => CalendarSyncSheet.show(context, upcoming),
                  icon: const Icon(Icons.sync_rounded, size: 15),
                  label: const Text('Sinkron Kalender',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. INTERACTIVE THESIS TO-DO & ACTION ITEMS
  Widget _buildInteractiveTodoList() {
    if (_todoItems.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: AppColors.slate100,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.checklist_rtl_rounded,
                  size: 28, color: AppColors.slate400),
            ),
            const SizedBox(height: 10),
            const Text(
              'Belum Ada Target Catatan Skripsi',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Buat target mandiri seperti rencana revisi bab atau pengumpulan data.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.slate500),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _showAddTodoDialog,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'Tambah Rencana / Target Baru',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          ..._todoItems.map((item) {
            final isDone = item['isCompleted'] as bool;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: isDone ? AppColors.slate50 : AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDone ? AppColors.slate200 : AppColors.border,
                ),
              ),
              child: ListTile(
                dense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                leading: GestureDetector(
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final nextVal = !isDone;
                    setState(() {
                      item['isCompleted'] = nextVal;
                    });
                    try {
                      await ref
                          .read(supabaseServiceProvider)
                          .toggleStudentTodo(item['id'] as String, nextVal);
                    } catch (_) {}
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.success : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDone ? AppColors.success : AppColors.slate400,
                        width: 2,
                      ),
                    ),
                    child: isDone
                        ? const Icon(Icons.check,
                            size: 16, color: AppColors.white)
                        : null,
                  ),
                ),
                title: Text(
                  item['title'],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDone ? AppColors.slate400 : AppColors.slate900,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  item['subtitle'],
                  style: TextStyle(
                    fontSize: 11,
                    color: isDone ? AppColors.slate400 : AppColors.slate500,
                  ),
                ),
                trailing: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert,
                      size: 18, color: AppColors.slate400),
                  onSelected: (val) async {
                    if (val == 'delete') {
                      final todoId = item['id'] as String;
                      setState(() {
                        _todoItems.removeWhere((i) => i['id'] == todoId);
                      });
                      try {
                        await ref
                            .read(supabaseServiceProvider)
                            .deleteStudentTodo(todoId);
                      } catch (_) {}
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline,
                              size: 16, color: AppColors.danger),
                          SizedBox(width: 8),
                          Text('Hapus Target',
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.danger)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
          InkWell(
            onTap: _showAddTodoDialog,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text(
                    'Tambah Rencana / Target Baru',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 6. THESIS TOPIC CARD
  Widget _buildThesisTopicCard() {
    if (_isLoadingTopic) {
      return const AppCard(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.primary),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Memeriksa status pengajuan topik skripsi...',
                style: TextStyle(fontSize: 12, color: AppColors.slate500),
              ),
            ),
          ],
        ),
      );
    }

    if (_latestTopic == null) {
      return AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.post_add_rounded,
                      color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum Ada Pengajuan Topik',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slate900),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Mulai ajukan usulan judul dan topik skripsi Anda untuk ditinjau oleh calon dosen pembimbing.',
                        style: TextStyle(
                            fontSize: 11,
                            color: AppColors.slate500,
                            height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 10),
                    ),
                    onPressed: () async {
                      await context.push('/student/topic/new');
                      _loadLatestTopic();
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text(
                      'Ajukan Topik',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.slate700,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 12),
                  ),
                  onPressed: () async {
                    await context.push('/student/topic');
                    _loadLatestTopic();
                  },
                  child: const Text('Daftar',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final topic = _latestTopic!;
    return AppCard(
      onTap: () async {
        await context.push('/student/topic/detail/${topic.id}');
        _loadLatestTopic();
      },
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(Icons.auto_stories_rounded,
                            color: AppColors.primary, size: 17),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Judul Skripsi',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                  StatusBadge.fromStatus(topic.status.name.toUpperCase()),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                topic.title,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                    height: 1.35),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                topic.lecturerName != null
                    ? 'Pembimbing: ${topic.lecturerName}'
                    : 'Calon Pembimbing Ditentukan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.slate500,
                    fontWeight: FontWeight.w500),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: 18),
              if (topic.status == TopicStatus.draft ||
                  topic.status == TopicStatus.revision)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: topic.status == TopicStatus.revision
                          ? AppColors.warning
                          : AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onPressed: () async {
                      await context.push('/student/topic/edit/${topic.id}',
                          extra: topic);
                      _loadLatestTopic();
                    },
                    icon: const Icon(Icons.edit_note_rounded, size: 16),
                    label: Text(
                      topic.status == TopicStatus.revision
                          ? 'Revisi & Ajukan Ulang Topik'
                          : 'Lanjutkan & Ajukan Draf',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                )
              else if (topic.status == TopicStatus.approved) ...[
                if (_activeChangeRequest != null &&
                    _activeChangeRequest!.isPending)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      'Menunggu Review Ganti Topik: "${_activeChangeRequest!.reason}"',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning),
                    ),
                  )
                else if (_activeChangeRequest != null &&
                    _activeChangeRequest!.isRejected)
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Permohonan ganti topik ditolak',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.danger),
                        ),
                      ),
                      TextButton(
                        onPressed: _showRequestTopicChangeModal,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Ajukan Lagi',
                            style: TextStyle(
                                fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: _showRequestTopicChangeModal,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.slate50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.swap_horiz_rounded,
                                  size: 14, color: AppColors.slate700),
                              SizedBox(width: 5),
                              Text(
                                'Ganti Topik',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.slate700),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Row(
                        children: [
                          Text(
                            'Detail Pengajuan',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary),
                          ),
                          SizedBox(width: 3),
                          Icon(Icons.arrow_forward_rounded,
                              size: 14, color: AppColors.primary),
                        ],
                      ),
                    ],
                  ),
              ] else
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Lihat Detail Pengajuan',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                    Icon(Icons.arrow_forward_rounded,
                        size: 14, color: AppColors.primary),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _fetchContextualAiTip() async {
    if (_isLoadingAiTip) return;
    final title = _studentThesis?.title ?? _latestTopic?.title ?? '';
    final stageIdx = (_currentStageOrder - 1).clamp(0, _stages.length - 1);
    final stageName = _stages[stageIdx]['name'] as String;

    setState(() => _isLoadingAiTip = true);
    try {
      final res = await ref.read(mlApiServiceProvider).generateSmartTipWithAi(
            thesisTitle: title,
            stageOrder: _currentStageOrder,
            stageName: stageName,
            progressPercentage: _overallProgress.clamp(0.0, 100.0).toDouble(),
            totalConsultations: _consultations.length,
          );
      if (mounted && res.tip.isNotEmpty) {
        setState(() {
          _aiTipText = res.tip;
          _aiTipCategory = res.category;
          _isLoadingAiTip = false;
        });
      } else if (mounted) {
        setState(() => _isLoadingAiTip = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingAiTip = false);
        AppSnackBar.info(
          context,
          'Tip AI belum tersedia saat ini ($e). Menampilkan tip lokal.',
        );
      }
    }
  }

  // 7. SMART TIPS ROTATOR (Lokal + Gemini AI Kontekstual)
  Widget _buildSmartTipCard() {
    final isAiTip = _aiTipText != null && _aiTipText!.isNotEmpty;
    final headerText = isAiTip
        ? 'Tips AI • ${_aiTipCategory ?? 'Skripsi'}'
        : 'Tips Tahap $_currentStageOrder • Bimbingan';
    final displayTip =
        isAiTip ? _aiTipText! : _tips[_currentTipIndex].replaceFirst('💡 ', '');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isAiTip ? AppColors.accentLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isAiTip ? AppColors.accent : AppColors.primary)
              .withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: isAiTip
                ? const AppSvgIcon(
                    AppIcons.starsMinimal,
                    color: AppColors.accent,
                    size: 18,
                  )
                : const Icon(
                    Icons.lightbulb_outline_rounded,
                    color: AppColors.primary,
                    size: 18,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        headerText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isAiTip
                              ? AppColors.accent
                              : AppColors.primaryDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _isLoadingAiTip ? null : _fetchContextualAiTip,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isLoadingAiTip)
                              const SizedBox(
                                width: 10,
                                height: 10,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: AppColors.accent,
                                ),
                              )
                            else
                              const AppSvgIcon(
                                AppIcons.starsMinimal,
                                size: 12,
                                color: AppColors.accent,
                              ),
                            const SizedBox(width: 4),
                            const Text(
                              'Tip AI',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _aiTipText = null;
                          _currentTipIndex =
                              (_currentTipIndex + 1) % _tips.length;
                        });
                      },
                      child: const Row(
                        children: [
                          Text(
                            'Ganti Tip',
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary),
                          ),
                          SizedBox(width: 3),
                          Icon(Icons.refresh_rounded,
                              size: 13, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    displayTip,
                    key: ValueKey<String>(displayTip),
                    style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.slate700,
                        height: 1.45),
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
