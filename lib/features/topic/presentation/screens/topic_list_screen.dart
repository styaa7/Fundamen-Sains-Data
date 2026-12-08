import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/models/topic_model.dart';
import '../../../../core/models/topic_change_request_model.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class _TopicListCache {
  List<TopicSubmission> topics = const [];
  TopicChangeRequest? activeChangeRequest;
  bool hasApprovedTopic = false;
}

class TopicListScreen extends ConsumerStatefulWidget {
  const TopicListScreen({super.key});

  @override
  ConsumerState<TopicListScreen> createState() => _TopicListScreenState();
}

class _TopicListScreenState extends ConsumerState<TopicListScreen> {
  static final Map<String, _TopicListCache> _cacheByKey = {};

  List<TopicSubmission> _topics = [];
  TopicChangeRequest? _activeChangeRequest;
  bool _hasApprovedTopic = false;
  bool _isLoading = true;
  bool _hasCachedData = false;

  @override
  void initState() {
    super.initState();
    _restoreFromCache();
    _loadTopics();
  }

  String? get _cacheKey {
    final user = ref.read(authControllerProvider).userProfile;
    if (user == null) return null;
    return '${user.id}:${user.role.name}';
  }

  void _restoreFromCache() {
    final key = _cacheKey;
    if (key == null) return;
    final cached = _cacheByKey[key];
    if (cached == null) return;

    _topics = cached.topics;
    _activeChangeRequest = cached.activeChangeRequest;
    _hasApprovedTopic = cached.hasApprovedTopic;
    _isLoading = false;
    _hasCachedData = true;
  }

  Future<void> _loadTopics() async {
    if (!_hasCachedData && mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    final auth = ref.read(authControllerProvider);
    final user = auth.userProfile;
    final service = ref.read(supabaseServiceProvider);

    try {
      List<TopicSubmission> list;
      TopicChangeRequest? changeReq;
      bool hasApproved = false;

      if (user?.role == UserRole.mahasiswa) {
        if (user != null) {
          final results = await Future.wait<dynamic>([
            service.fetchTopics(studentId: user.id),
            service.fetchActiveTopicChangeRequest(user.id),
            service.hasApprovedTopic(user.id),
          ]);
          list = results[0] as List<TopicSubmission>;
          changeReq = results[1] as TopicChangeRequest?;
          hasApproved = (results[2] as bool) ||
              list.any((t) => t.status == TopicStatus.approved);
        } else {
          list = await service.fetchTopics(studentId: user?.id);
        }
      } else if (user?.role == UserRole.dosen) {
        list = await service.fetchTopics(lecturerId: user?.id);
        list = list.where((t) => t.status != TopicStatus.draft).toList();
      } else {
        list = await service.fetchTopics(allowedStatuses: ['SUBMITTED', 'APPROVED', 'REVISION']);
        list = list.where((t) => t.status != TopicStatus.draft).toList();
      }

      final key = _cacheKey;
      if (key != null) {
        _cacheByKey.putIfAbsent(key, _TopicListCache.new)
          ..topics = list
          ..activeChangeRequest = changeReq
          ..hasApprovedTopic = hasApproved;
      }

      if (mounted) {
        setState(() {
          _topics = list;
          _activeChangeRequest = changeReq;
          _hasApprovedTopic = hasApproved;
          _isLoading = false;
          _hasCachedData = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showRequestTopicChangeModal([TopicSubmission? approvedTopic]) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    TopicSubmission? targetTopic = approvedTopic;
    if (targetTopic == null) {
      final matching = _topics.where((t) => t.status == TopicStatus.approved);
      if (matching.isNotEmpty) {
        targetTopic = matching.first;
      } else if (_topics.isNotEmpty) {
        targetTopic = _topics.first;
      }
    }

    final targetTitle = targetTopic?.title ?? 'Topik Skripsi Saat Ini';
    final lecturerName = targetTopic?.lecturerName ?? 'Dosen Pembimbing';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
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
                        child: const Icon(Icons.swap_horiz_rounded, color: AppColors.warning, size: 22),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Permohonan Pergantian Topik',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate900),
                            ),
                            Text(
                              'Ajukan permohonan ke dosen untuk ganti judul skripsi',
                              style: TextStyle(fontSize: 11, color: AppColors.slate500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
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
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.slate500),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          targetTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Dosen Pembimbing: $lecturerName',
                          style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Alasan Mengapa Ganti Topik *',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate800),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: reasonController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Jelaskan secara rinci alasan dan kendala mengapa Anda ingin mengganti topik skripsi ini (minimal 15 karakter)...',
                      hintStyle: const TextStyle(fontSize: 12, color: AppColors.slate400),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                      Icon(Icons.info_outline_rounded, size: 14, color: AppColors.slate500),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Jika disetujui dosen, fitur pengajuan topik baru akan aktif kembali.',
                          style: TextStyle(fontSize: 11, color: AppColors.slate500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                        child: const Text('Batal', style: TextStyle(color: AppColors.slate500)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                if (formKey.currentState?.validate() ?? false) {
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    final auth = ref.read(authControllerProvider);
                                    final user = auth.userProfile;
                                    final service = ref.read(supabaseServiceProvider);

                                    await service.submitTopicChangeRequest(
                                      studentId: user?.id ?? '',
                                      lecturerId: targetTopic?.lecturerId ?? '',
                                      reason: reasonController.text.trim(),
                                      currentTopicId: targetTopic?.id,
                                    );

                                    if (context.mounted) {
                                      Navigator.pop(ctx);
                                      AppSnackBar.success(
                                        context,
                                        'Permohonan pergantian topik berhasil dikirim ke dosen!',
                                      );
                                      _loadTopics();
                                    }
                                  } catch (e) {
                                    setModalState(() => isSubmitting = false);
                                    if (context.mounted) {
                                      AppSnackBar.error(
                                        context,
                                        'Gagal mengirim permohonan: $e',
                                      );
                                    }
                                  }
                                }
                              },
                        icon: isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(color: AppColors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.send_rounded, size: 16),
                        label: Text(isSubmitting ? 'Mengirim...' : 'Kirim Permohonan'),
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

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final isStudent = auth.userProfile?.role == UserRole.mahasiswa;
    final isLecturer = auth.userProfile?.role == UserRole.dosen;
    final isDesktop = BentoResponsive.isDesktop(context);

    Widget? primaryActionFab;
    Widget? desktopTopAction;

    if (isStudent) {
      if (_hasApprovedTopic) {
        if (_activeChangeRequest != null && _activeChangeRequest!.isPending) {
          primaryActionFab = FloatingActionButton.extended(
            backgroundColor: AppColors.slate400,
            shape: const StadiumBorder(),
            icon: const Icon(Icons.lock_outline_rounded, color: AppColors.white),
            label: const Text('Menunggu Review Dosen',
                style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w600)),
            onPressed: () {
              AppSnackBar.info(
                context,
                'Permohonan pergantian topik Anda sedang ditinjau oleh dosen pembimbing.',
              );
            },
          );
        } else {
          primaryActionFab = FloatingActionButton.extended(
            backgroundColor: AppColors.primary,
            shape: const StadiumBorder(),
            icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.white),
            label: const Text('Ganti Topik Skripsi',
                style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w600)),
            onPressed: () => _showRequestTopicChangeModal(),
          );
          desktopTopAction = OutlinedButton.icon(
            onPressed: () => _showRequestTopicChangeModal(),
            icon: const Icon(Icons.swap_horiz_rounded, size: 17, color: AppColors.primary),
            label: const Text('Ganti Topik', style: TextStyle(color: AppColors.primary)),
          );
        }
      } else {
        primaryActionFab = FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          shape: const StadiumBorder(),
          icon: const Icon(Icons.add_rounded, color: AppColors.white),
          label: const Text('Ajukan Topik Baru',
              style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w600)),
          onPressed: () async {
            await context.push('/student/topic/new');
            _loadTopics();
          },
        );
        desktopTopAction = ElevatedButton.icon(
          onPressed: () async {
            await context.push('/student/topic/new');
            _loadTopics();
          },
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Ajukan Topik Baru'),
        );
      }
    }

    return BentoShell(
      activeRoute: isLecturer ? '/lecturer/submissions' : '/student/topic',
      title: isStudent ? 'Topik Skripsi Saya' : 'Review Pengajuan Topik',
      subtitle: isStudent
          ? 'Kelola pengajuan judul, revisi, dan status persetujuan pembimbing'
          : 'Tinjau pengajuan topik mahasiswa beserta AI Evaluasi Dosen',
      actions: desktopTopAction != null ? [desktopTopAction] : null,
      mobileActions: const [],
      floatingActionButton: isDesktop ? null : primaryActionFab,
      onRefresh: _loadTopics,
      child: _isLoading
          ? const LoadingShimmer()
          : _topics.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: EmptyStateView(
                    title: 'Belum Ada Pengajuan Topik',
                    description: isStudent
                        ? 'Anda belum mengajukan judul/topik skripsi. Klik tombol di bawah untuk membuat pengajuan baru.'
                        : 'Belum ada mahasiswa yang mengajukan topik skripsi kepada Anda.',
                    icon: Icons.article_outlined,
                    actionLabel: isStudent && !_hasApprovedTopic ? 'Ajukan Topik Sekarang' : null,
                    onAction: isStudent && !_hasApprovedTopic
                        ? () async {
                            await context.push('/student/topic/new');
                            _loadTopics();
                          }
                        : null,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isStudent && _hasApprovedTopic) ...[
                      if (_activeChangeRequest != null && _activeChangeRequest!.isPending) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.warningLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.hourglass_top_rounded, color: AppColors.warning, size: 18),
                                  SizedBox(width: 8),
                                  Text(
                                    'Permohonan Ganti Topik Sedang Ditinjau',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.warning),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Alasan: "${_activeChangeRequest!.reason}"',
                                style: const TextStyle(fontSize: 12, color: AppColors.slate700, fontStyle: FontStyle.italic),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Pengajuan topik baru dinonaktifkan sementara hingga permohonan disetujui dosen.',
                                style: TextStyle(fontSize: 11, color: AppColors.slate500),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.verified_rounded, color: AppColors.success, size: 20),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Topik Skripsi Telah Disetujui',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.success),
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                    onPressed: () => _showRequestTopicChangeModal(),
                                    child: const Text('Ganti Topik'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Pengajuan topik baru dinonaktifkan. Anda dapat mengajukan pergantian topik jika diperlukan.',
                                style: TextStyle(fontSize: 11.5, color: AppColors.slate600, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    BentoResponsiveGrid(
                      children: _topics.map((item) {
                        return AppCard(
                          onTap: () async {
                            await context.push('/student/topic/detail/${item.id}');
                            _loadTopics();
                          },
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
                                      StatusBadge.fromStatus(item.status.name.toUpperCase()),
                                      Text(
                                        AppDateFormat.formatMedium(item.createdAt),
                                        style: const TextStyle(fontSize: 11, color: AppColors.slate400),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    item.title,
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900),
                                  ),
                                  if (item.studentName != null && item.studentName!.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Mahasiswa: ${item.studentName}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Text(
                                    item.description.isNotEmpty ? item.description : item.background,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.slate600, height: 1.4),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (isStudent && (item.status == TopicStatus.draft || item.status == TopicStatus.revision)) ...[
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: item.status == TopicStatus.revision ? AppColors.warning : AppColors.primary,
                                          foregroundColor: AppColors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                        ),
                                        onPressed: () async {
                                          await context.push('/student/topic/edit/${item.id}', extra: item);
                                          _loadTopics();
                                        },
                                        icon: const Icon(Icons.edit_note_rounded, size: 16),
                                        label: Text(
                                          item.status == TopicStatus.revision ? 'Revisi & Ajukan Ulang' : 'Lanjutkan & Ajukan Draf',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Divider(height: 20, color: AppColors.border),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Buka Detail Evaluasi',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                                      Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.primary),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 70),
                  ],
                ),
    );
  }
}
