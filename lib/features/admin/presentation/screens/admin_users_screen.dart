import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/registration_request_model.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/bento_shell.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_shimmer.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen>
    with SingleTickerProviderStateMixin {
  static final Map<String, List<Map<String, dynamic>>> _usersCacheById = {};
  static final Map<String, List<RegistrationRequest>> _requestsCacheById = {};

  late final TabController _tabController;
  final _searchController = TextEditingController();
  String _selectedRole = 'all'; // 'all', 'mahasiswa', 'dosen'
  String _selectedRequestStatus = 'PENDING'; // 'PENDING', 'ALL', 'APPROVED', 'REJECTED'
  List<Map<String, dynamic>> _users = [];
  List<RegistrationRequest> _requests = [];
  String? _selectedRequestId;
  bool _isLoading = true;
  bool _isLoadingRequests = true;
  bool _hasCachedUsers = false;
  bool _hasCachedRequests = false;
  String? _requestsError;
  SupabaseService? _supabaseService;
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _restoreFromCache();
    _loadUsers();
    _loadRegistrationRequests();
    _setupRealtime();
  }

  void _restoreFromCache() {
    final userId = ref.read(authControllerProvider).userProfile?.id;
    if (userId == null) return;

    final cachedUsers = _usersCacheById[userId];
    if (cachedUsers != null) {
      _users = cachedUsers;
      _isLoading = false;
      _hasCachedUsers = true;
    }

    final cachedRequests = _requestsCacheById[userId];
    if (cachedRequests != null) {
      _requests = cachedRequests;
      _selectedRequestId = cachedRequests.isNotEmpty ? cachedRequests.first.id : null;
      _isLoadingRequests = false;
      _hasCachedRequests = true;
    }
  }

  void _setupRealtime() {
    _supabaseService = ref.read(supabaseServiceProvider);
    _realtimeChannel = _supabaseService!.subscribeToTables(
      channelName: 'realtime-admin-users',
      tables: ['profiles', 'registration_requests'],
      onChange: () {
        if (mounted) {
          _loadUsers();
          _loadRegistrationRequests();
        }
      },
    );
  }

  @override
  void dispose() {
    _supabaseService?.removeRealtimeChannel(_realtimeChannel);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final isDefaultQuery =
        _selectedRole == 'all' && _searchController.text.trim().isEmpty;
    if ((!_hasCachedUsers || !isDefaultQuery) && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final service = ref.read(supabaseServiceProvider);
      final list = await service.fetchAdminUsers(
        roleFilter: _selectedRole == 'all' ? null : _selectedRole,
        searchQuery: _searchController.text.trim(),
      );
      if (isDefaultQuery) {
        final userId = ref.read(authControllerProvider).userProfile?.id;
        if (userId != null) {
          _usersCacheById[userId] = list;
        }
      }
      if (mounted) {
        setState(() {
          _users = list;
          _isLoading = false;
          if (isDefaultQuery) _hasCachedUsers = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRegistrationRequests() async {
    final isDefaultStatus = _selectedRequestStatus == 'PENDING';
    if ((!_hasCachedRequests || !isDefaultStatus) && mounted) {
      setState(() {
        _isLoadingRequests = true;
        _requestsError = null;
      });
    }
    try {
      final service = ref.read(supabaseServiceProvider);
      final list = await service.fetchAdminRegistrationRequests(
        statusFilter: _selectedRequestStatus,
      );
      if (isDefaultStatus) {
        final userId = ref.read(authControllerProvider).userProfile?.id;
        if (userId != null) {
          _requestsCacheById[userId] = list;
        }
      }
      if (mounted) {
        setState(() {
          _requests = list;
          if (_requests.isEmpty) {
            _selectedRequestId = null;
          } else if (_selectedRequestId == null ||
              !_requests.any((r) => r.id == _selectedRequestId)) {
            _selectedRequestId = _requests.first.id;
          }
          _isLoadingRequests = false;
          if (isDefaultStatus) _hasCachedRequests = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _requestsError = e.toString();
          _isLoadingRequests = false;
        });
      }
    }
  }

  Widget _buildCardImageViewer(RegistrationRequest req, {double height = 240}) {
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          color: AppColors.slate100,
          child: FutureBuilder<String>(
            future: ref
                .read(supabaseServiceProvider)
                .createVerificationCardSignedUrl(req.cardImagePath),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (snapshot.hasError || !snapshot.hasData) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Gagal memuat foto kartu: ${snapshot.error ?? 'URL kosong'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.danger,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.network(
                  snapshot.data!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, err, __) => Center(
                    child: Text(
                      'Gambar tidak dapat ditampilkan: $err',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showCardPreviewDialog(RegistrationRequest req) {
    final isStudent = req.requestedRole == UserRole.mahasiswa;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isStudent
                            ? 'Foto KTM — ${req.fullName}'
                            : 'Kartu Dosen — ${req.fullName}',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  '${isStudent ? 'NIM' : 'NIDN'}: ${req.identifierNumber} • ${req.universityName ?? '-'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
                const SizedBox(height: 12),
                _buildCardImageViewer(req, height: 320),
                const SizedBox(height: 8),
                const Text(
                  'Cubit / scroll untuk memperbesar gambar kartu.',
                  style: TextStyle(fontSize: 11, color: AppColors.slate400),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmApproveRequest(RegistrationRequest req) {
    final isStudent = req.requestedRole == UserRole.mahasiswa;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Setujui Pendaftaran?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Aktifkan akun ${req.fullName} (${isStudent ? 'NIM' : 'NIDN'}: ${req.identifierNumber}) sebagai ${req.requestedRole.displayName}?',
          style: const TextStyle(fontSize: 13, color: AppColors.slate600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.slate500)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref
                    .read(supabaseServiceProvider)
                    .approveRegistrationRequest(req.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Akun ${req.fullName} berhasil disetujui!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                  _loadRegistrationRequests();
                  _loadUsers();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menyetujui: $e'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            child: const Text('Setujui & Aktifkan'),
          ),
        ],
      ),
    );
  }

  void _showRejectRequestDialog(RegistrationRequest req) {
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Tolak Pengajuan Akun',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pendaftar: ${req.fullName} (${req.identifierNumber})',
                style: const TextStyle(fontSize: 12.5, color: AppColors.slate600),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Alasan Penolakan',
                hint: 'Mis. Foto KTM buram / bukan mahasiswa aktif / NIM sudah terdaftar',
                controller: reasonCtrl,
                maxLines: 3,
                validator: (val) => val == null || val.trim().length < 3
                    ? 'Alasan wajib diisi minimal 3 karakter'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.slate500)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              try {
                await ref
                    .read(supabaseServiceProvider)
                    .rejectRegistrationRequest(req.id, reasonCtrl.text.trim());
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Pengajuan telah ditolak.'),
                      backgroundColor: AppColors.warning,
                    ),
                  );
                  _loadRegistrationRequests();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menolak: $e'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            child: const Text('Tolak Pengajuan'),
          ),
        ],
      ),
    );
  }

  void _showEditUserDialog(Map<String, dynamic> user) {
    final nameCtrl = TextEditingController(text: user['full_name'] ?? '');
    final idNumCtrl = TextEditingController(text: user['identifier_number'] ?? '');
    final emailCtrl = TextEditingController(text: user['email'] ?? '');
    final phoneCtrl = TextEditingController(text: user['phone_number'] ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.edit_outlined, color: AppColors.primary, size: 22),
                SizedBox(width: 8),
                Text('Edit Data Pengguna', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      label: 'Nama Lengkap',
                      controller: nameCtrl,
                      validator: (val) => val == null || val.isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: user['role'] == 'mahasiswa' ? 'NIM' : 'NIDN / NIP',
                      controller: idNumCtrl,
                      validator: (val) => val == null || val.isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Email Kampus',
                      controller: emailCtrl,
                      validator: (val) => val == null || !val.contains('@') ? 'Email tidak valid' : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Nomor Telepon (WhatsApp)',
                      controller: phoneCtrl,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: AppColors.slate500)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => isSaving = true);
                        try {
                          await ref.read(supabaseServiceProvider).updateAdminUserProfile(
                                userId: user['id'] as String,
                                fullName: nameCtrl.text.trim(),
                                identifierNumber: idNumCtrl.text.trim(),
                                email: emailCtrl.text.trim(),
                                phoneNumber: phoneCtrl.text.trim(),
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Data pengguna berhasil diperbarui!'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                            _loadUsers();
                          }
                        } catch (e) {
                          setDialogState(() => isSaving = false);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text('Gagal menyimpan: $e'), backgroundColor: AppColors.danger),
                            );
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white))
                    : const Text('Simpan Perubahan'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteUser(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Pengguna', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(
          'Apakah Anda yakin ingin menghapus permanen akun ${user['full_name']} (${user['email']})?\n\nSeluruh data profil, skripsi, bimbingan, pengajuan registrasi, foto KTM/kartu, serta akun login-nya akan dihapus. Jika pengguna masuk lagi dengan Google, mereka harus mendaftar & mengisi data ulang.',
          style: const TextStyle(fontSize: 13, color: AppColors.slate600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.slate500)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(supabaseServiceProvider).deleteAdminUserProfile(user['id'] as String);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Akun dan seluruh datanya berhasil dihapus permanen.'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                  _loadUsers();
                  _loadRegistrationRequests();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal menghapus: $e'), backgroundColor: AppColors.danger),
                  );
                }
              }
            },
            child: const Text('Hapus Akun'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _requests
        .where((r) => r.status == RegistrationStatus.pending)
        .length;

    return BentoShell(
      activeRoute: '/admin/users',
      pendingBadgeCount: pendingCount,
      title: 'Kelola Mahasiswa & Dosen',
      subtitle: 'Manajemen pengguna aktif & verifikasi pendaftaran KTM/Kartu Dosen',
      useScrollView: false,
      bottom: TabBar(
        controller: _tabController,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.slate500,
        indicatorColor: AppColors.primary,
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        tabs: [
          const Tab(text: 'Pengguna Aktif'),
          Tab(
            text: pendingCount > 0
                ? 'Verifikasi Pendaftar ($pendingCount)'
                : 'Verifikasi Pendaftar',
          ),
        ],
      ),
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildActiveUsersTab(),
          _buildVerificationRequestsTab(),
        ],
      ),
    );
  }

  Widget _buildActiveUsersTab() {
    return Column(
        children: [
          // Search & Filter Box
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => _loadUsers(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, NIM, NIDN, atau email...',
                    hintStyle: const TextStyle(fontSize: 13, color: AppColors.slate400),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.slate400),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              _loadUsers();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.slate50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildRoleChip('Semua Role', 'all'),
                    const SizedBox(width: 8),
                    _buildRoleChip('Mahasiswa', 'mahasiswa'),
                    const SizedBox(width: 8),
                    _buildRoleChip('Dosen', 'dosen'),
                  ],
                ),
              ],
            ),
          ),

          // User List
          Expanded(
            child: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: LoadingShimmer(),
                  )
                : RefreshIndicator(
                    onRefresh: _loadUsers,
                    color: AppColors.primary,
                    child: _users.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 60),
                              EmptyStateView(
                                title: 'Pengguna Tidak Ditemukan',
                                description: 'Tidak ada data mahasiswa atau dosen yang cocok dengan kriteria pencarian.',
                                icon: Icons.people_outline_rounded,
                              ),
                            ],
                          )
                        : SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.all(16),
                            child: BentoResponsiveGrid(
                              children: _users.map((u) {
                                final isStudent = u['role'] == 'mahasiswa';
                                final fullName = u['full_name'] ?? 'Tanpa Nama';
                                final idNum = u['identifier_number'] ?? '-';
                                final email = u['email'] ?? '-';

                                return AppCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: isStudent ? AppColors.primaryLight : AppColors.accentLight,
                                        child: Text(
                                          fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: isStudent ? AppColors.primary : AppColors.accent,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    fullName,
                                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: isStudent ? AppColors.primaryLight : AppColors.accentLight,
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Text(
                                                    isStudent ? 'Mahasiswa' : 'Dosen',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w600,
                                                      color: isStudent ? AppColors.primary : AppColors.accent,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${isStudent ? 'NIM' : 'NIDN'}: $idNum • $email',
                                              style: const TextStyle(fontSize: 11.5, color: AppColors.slate500, height: 1.35),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.slate400),
                                        onSelected: (val) {
                                          if (val == 'edit') {
                                            _showEditUserDialog(u);
                                          } else if (val == 'delete') {
                                            _confirmDeleteUser(u);
                                          }
                                        },
                                        itemBuilder: (ctx) => [
                                          const PopupMenuItem(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                                                SizedBox(width: 8),
                                                Text('Edit Data', style: TextStyle(fontSize: 12)),
                                              ],
                                            ),
                                          ),
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Row(
                                              children: [
                                                Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                                                SizedBox(width: 8),
                                                Text('Hapus Pengguna', style: TextStyle(fontSize: 12, color: AppColors.danger)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                  ),
          ),
        ],
      );
  }

  Widget _buildVerificationRequestsTab() {
    return Column(
      children: [
        Container(
          color: AppColors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildRequestStatusChip('Menunggu', 'PENDING'),
                const SizedBox(width: 8),
                _buildRequestStatusChip('Disetujui', 'APPROVED'),
                const SizedBox(width: 8),
                _buildRequestStatusChip('Ditolak', 'REJECTED'),
                const SizedBox(width: 8),
                _buildRequestStatusChip('Semua', 'ALL'),
              ],
            ),
          ),
        ),
        Expanded(
          child: _isLoadingRequests
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: LoadingShimmer(),
                )
              : RefreshIndicator(
                  onRefresh: _loadRegistrationRequests,
                  color: AppColors.primary,
                  child: _requestsError != null
                      ? ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            EmptyStateView(
                              title: 'Gagal Memuat Pengajuan',
                              description: _requestsError!,
                              icon: Icons.error_outline_rounded,
                            ),
                          ],
                        )
                      : _requests.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 60),
                                EmptyStateView(
                                  title: 'Tidak Ada Pengajuan',
                                  description:
                                      'Belum ada pendaftar Google baru pada status ini.',
                                  icon: Icons.verified_user_outlined,
                                ),
                              ],
                            )
                          : BentoResponsive.isDesktop(context)
                              ? _buildDesktopVerificationWorkspace()
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _requests.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) =>
                                      _buildRegistrationRequestCard(
                                        _requests[index],
                                      ),
                                ),
                ),
        ),
      ],
    );
  }

  Widget _buildRequestStatusChip(String label, String value) {
    final isSelected = _selectedRequestStatus == value;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedRequestStatus = value);
        _loadRegistrationRequests();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.white : AppColors.slate600,
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopVerificationWorkspace() {
    final selectedReq = _requests.firstWhere(
      (r) => r.id == _selectedRequestId,
      orElse: () => _requests.first,
    );

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 7,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: BentoResponsiveGrid(
                equalRowHeight: false,
                children: _requests.map((req) {
                  return _buildRegistrationRequestCard(
                    req,
                    isSelected: req.id == selectedReq.id,
                    onSelect: () => setState(() => _selectedRequestId = req.id),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            flex: 5,
            child: SingleChildScrollView(
              child: _buildInspectionPanel(selectedReq),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInspectionPanel(RegistrationRequest req) {
    final isStudent = req.requestedRole == UserRole.mahasiswa;
    final isPending = req.status == RegistrationStatus.pending;
    final hasConflict =
        req.identifierExistsInProfiles || req.emailExistsInProfiles;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PANEL INSPEKSI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isStudent
                          ? 'Inspeksi Dokumen KTM'
                          : 'Inspeksi Kartu Dosen',
                      style: AppTheme.displayFont(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.slate900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${req.fullName} (${req.identifierNumber})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
              const BentoPillBadge(
                label: 'Terpilih',
                color: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildCardImageViewer(req, height: 220),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _showCardPreviewDialog(req),
              icon: const Icon(Icons.zoom_in_rounded, size: 16),
              label: const Text('Perbesar Foto', style: TextStyle(fontSize: 12)),
            ),
          ),
          const Divider(height: 20),
          const Text(
            'CHECKLIST VERIFIKASI',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: AppColors.slate500,
            ),
          ),
          const SizedBox(height: 10),
          _buildCheckBanner(
            icon: Icons.badge_outlined,
            color: AppColors.primary,
            bgColor: AppColors.slate50,
            text:
                '${isStudent ? 'NIM' : 'NIDN'} pendaftar: ${req.identifierNumber}',
          ),
          const SizedBox(height: 6),
          _buildCheckBanner(
            icon: hasConflict
                ? Icons.warning_amber_rounded
                : Icons.check_circle_outline_rounded,
            color: hasConflict ? AppColors.danger : AppColors.success,
            bgColor: hasConflict ? AppColors.dangerLight : AppColors.successLight,
            text: hasConflict
                ? 'Konflik terdeteksi: NIM/NIDN atau email sudah terdaftar.'
                : 'Belum terdaftar di sistem (NIM/NIDN & email bersih).',
          ),
          const SizedBox(height: 6),
          _buildCheckBanner(
            icon: Icons.mail_outline_rounded,
            color: AppColors.slate700,
            bgColor: AppColors.slate50,
            text: 'Email Google: ${req.email}',
          ),
          if (isPending) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed:
                        hasConflict ? null : () => _confirmApproveRequest(req),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                    label: const Text('Setujui & Aktifkan'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRejectRequestDialog(req),
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('Tolak'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRegistrationRequestCard(
    RegistrationRequest req, {
    bool isSelected = false,
    VoidCallback? onSelect,
  }) {
    final isStudent = req.requestedRole == UserRole.mahasiswa;
    final isPending = req.status == RegistrationStatus.pending;
    final isApproved = req.status == RegistrationStatus.approved;

    return AppCard(
      onTap: onSelect,
      border: isSelected
          ? Border.all(color: AppColors.primary, width: 1.6)
          : null,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  req.fullName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: isStudent
                      ? AppColors.primaryLight
                      : AppColors.accentLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isStudent ? 'Mahasiswa' : 'Dosen',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isStudent ? AppColors.primary : AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: isApproved
                      ? AppColors.successLight
                      : isPending
                          ? AppColors.warningLight
                          : AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  req.status.label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isApproved
                        ? AppColors.success
                        : isPending
                            ? AppColors.warning
                            : AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${isStudent ? 'NIM' : 'NIDN / NIP'}: ${req.identifierNumber}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.slate800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Email: ${req.email}',
            style: const TextStyle(fontSize: 12, color: AppColors.slate600),
          ),
          if (req.universityName != null && req.universityName!.isNotEmpty)
            Text(
              'Universitas: ${req.universityName}',
              style: const TextStyle(fontSize: 12, color: AppColors.slate600),
            ),
          Text(
            isStudent
                ? 'Fakultas/Prodi: ${req.faculty ?? '-'} • ${req.studyProgram ?? '-'} (${req.academicYear ?? '-'})'
                : 'Departemen/Prodi: ${req.department ?? '-'}',
            style: const TextStyle(fontSize: 12, color: AppColors.slate600),
          ),
          const SizedBox(height: 10),
          if (isPending) ...[
            if (req.identifierExistsInProfiles)
              _buildCheckBanner(
                icon: Icons.warning_amber_rounded,
                color: AppColors.danger,
                bgColor: AppColors.dangerLight,
                text:
                    'Sudah terdaftar: ${isStudent ? 'NIM' : 'NIDN'} ini sudah dipakai oleh ${req.existingProfileName ?? '-'} (${req.existingProfileEmail ?? '-'}).',
              )
            else if (req.emailExistsInProfiles)
              _buildCheckBanner(
                icon: Icons.warning_amber_rounded,
                color: AppColors.danger,
                bgColor: AppColors.dangerLight,
                text: 'Sudah terdaftar: Email Google ini sudah memiliki akun aktif.',
              )
            else if (req.duplicatePendingIdentifier)
              _buildCheckBanner(
                icon: Icons.info_outline_rounded,
                color: AppColors.warning,
                bgColor: AppColors.warningLight,
                text: 'Ada pengajuan pending lain dengan NIM/NIDN yang sama.',
              )
            else
              _buildCheckBanner(
                icon: Icons.verified_outlined,
                color: AppColors.success,
                bgColor: AppColors.successLight,
                text: 'Belum terdaftar di sistem (NIM/NIDN & Email baru).',
              ),
            const SizedBox(height: 10),
          ],
          if (!isPending &&
              req.rejectionReason != null &&
              req.rejectionReason!.trim().isNotEmpty) ...[
            _buildCheckBanner(
              icon: Icons.info_outline_rounded,
              color: AppColors.danger,
              bgColor: AppColors.dangerLight,
              text: 'Alasan ditolak: ${req.rejectionReason}',
            ),
            const SizedBox(height: 10),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _showCardPreviewDialog(req),
                icon: const Icon(Icons.badge_outlined, size: 16),
                label: Text(
                  isStudent ? 'Lihat Foto KTM' : 'Lihat Kartu Dosen',
                  style: const TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              if (isPending) ...[
                TextButton(
                  onPressed: () => _showRejectRequestDialog(req),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  child: const Text(
                    'Tolak',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
                ElevatedButton(
                  onPressed: (req.identifierExistsInProfiles ||
                          req.emailExistsInProfiles)
                      ? null
                      : () => _confirmApproveRequest(req),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Setujui',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              IconButton(
                tooltip: 'Hapus permanen akun & pengajuan ini',
                onPressed: () => _confirmDeleteUser({
                  'id': req.userId,
                  'full_name': req.fullName,
                  'email': req.email,
                }),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCheckBanner({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleChip(String label, String value) {
    final isSelected = _selectedRole == value;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedRole = value);
        _loadUsers();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.white : AppColors.slate600,
          ),
        ),
      ),
    );
  }
}
