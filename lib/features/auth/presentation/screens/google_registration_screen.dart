import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/models/registration_request_model.dart';
import '../../../../core/models/user_role.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/double_back_exit_scope.dart';
import '../controllers/auth_controller.dart';

class GoogleRegistrationScreen extends ConsumerStatefulWidget {
  const GoogleRegistrationScreen({super.key});

  @override
  ConsumerState<GoogleRegistrationScreen> createState() =>
      _GoogleRegistrationScreenState();
}

class _GoogleRegistrationScreenState
    extends ConsumerState<GoogleRegistrationScreen> {
  static const Map<String, List<String>> _campusFacultiesAndPrograms = {
    'Fakultas Teknologi Industri (FTI)': [
      'Informatika',
      'Sains Data',
      'Teknik Industri',
      'Teknik Elektro',
      'Teknik Mesin',
      'Teknik Kimia',
      'Rekayasa Tekstil',
    ],
    'Fakultas Teknik Sipil dan Perencanaan (FTSP)': [
      'Teknik Sipil',
      'Arsitektur',
      'Teknik Lingkungan',
    ],
    'Fakultas Bisnis dan Ekonomika (FBE)': [
      'Manajemen',
      'Akuntansi',
      'Ekonomi Pembangunan',
    ],
    'Fakultas Hukum (FH)': [
      'Ilmu Hukum',
    ],
    'Fakultas Ilmu Agama Islam (FIAI)': [
      'Pendidikan Agama Islam',
      'Ekonomi Islam',
      'Hukum Keluarga (Ahwal Syakhshiyah)',
    ],
    'Fakultas Matematika dan Ilmu Pengetahuan Alam (FMIPA)': [
      'Statistika',
      'Farmasi',
      'Kimia',
      'Pendidikan Kimia',
    ],
    'Fakultas Psikologi dan Ilmu Sosial Budaya (FPSB)': [
      'Psikologi',
      'Ilmu Komunikasi',
      'Hubungan Internasional',
      'Pendidikan Bahasa Inggris',
    ],
    'Fakultas Kedokteran (FK)': [
      'Kedokteran',
    ],
  };

  static final List<String> _allDepartments = [
    for (final programs in _campusFacultiesAndPrograms.values) ...programs,
  ];

  static final List<String> _recentAcademicYears = List.generate(
    7,
    (index) => (DateTime.now().year - index).toString(),
  );

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _idNumCtrl = TextEditingController();
  final _universityCtrl = TextEditingController();
  final _facultyCtrl = TextEditingController();
  final _studyProgramCtrl = TextEditingController();
  final _departmentCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String? _selectedFaculty = 'Fakultas Teknologi Industri (FTI)';
  String? _selectedStudyProgram = 'Informatika';
  String _selectedAcademicYear = _recentAcademicYears.first;
  String? _selectedDepartment = 'Informatika';
  UserRole _selectedRole = UserRole.mahasiswa;
  Uint8List? _pickedCardBytes;
  String _pickedCardName = '';
  String _pickedCardExt = 'jpg';
  bool _isEditingRejected = false;
  bool _initializedFromState = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _idNumCtrl.dispose();
    _universityCtrl.dispose();
    _facultyCtrl.dispose();
    _studyProgramCtrl.dispose();
    _departmentCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _prefillIfNeeded(AuthState auth) {
    if (_initializedFromState) return;
    _initializedFromState = true;

    final req = auth.registrationRequest;
    if (req != null) {
      _selectedRole = req.requestedRole;
      _nameCtrl.text = req.fullName;
      _idNumCtrl.text = req.identifierNumber;
      _universityCtrl.text = req.universityName ?? '';
      if (req.academicYear != null &&
          _recentAcademicYears.contains(req.academicYear)) {
        _selectedAcademicYear = req.academicYear!;
      } else {
        _selectedAcademicYear = _recentAcademicYears.first;
      }
      _phoneCtrl.text = req.phoneNumber ?? '';

      if (req.faculty != null && req.faculty!.isNotEmpty) {
        if (_campusFacultiesAndPrograms.containsKey(req.faculty)) {
          _selectedFaculty = req.faculty;
          final programs = _campusFacultiesAndPrograms[req.faculty]!;
          if (req.studyProgram != null && programs.contains(req.studyProgram)) {
            _selectedStudyProgram = req.studyProgram;
          } else {
            _selectedStudyProgram = '__OTHER__';
            _studyProgramCtrl.text = req.studyProgram ?? '';
          }
        } else {
          _selectedFaculty = '__OTHER__';
          _facultyCtrl.text = req.faculty!;
          _selectedStudyProgram = '__OTHER__';
          _studyProgramCtrl.text = req.studyProgram ?? '';
        }
      }

      if (req.department != null && req.department!.isNotEmpty) {
        if (_allDepartments.contains(req.department)) {
          _selectedDepartment = req.department;
        } else {
          _selectedDepartment = '__OTHER__';
          _departmentCtrl.text = req.department!;
        }
      }
    } else if (auth.authDisplayName != null && _nameCtrl.text.isEmpty) {
      _nameCtrl.text = auth.authDisplayName!;
    }
  }

  Future<void> _pickCardImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membaca file gambar. Coba pilih ulang.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }

    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran gambar maksimal 5 MB.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
      return;
    }

    setState(() {
      _pickedCardBytes = bytes;
      _pickedCardName = file.name;
      _pickedCardExt = file.extension ?? 'jpg';
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_pickedCardBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _selectedRole == UserRole.mahasiswa
                ? 'Foto KTM wajib diunggah untuk verifikasi mahasiswa aktif.'
                : 'Foto Kartu Dosen / Surat Tugas wajib diunggah untuk verifikasi.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final resolvedFaculty = _selectedFaculty == '__OTHER__'
        ? _facultyCtrl.text.trim()
        : (_selectedFaculty ?? '');
    final resolvedStudyProgram = _selectedStudyProgram == '__OTHER__'
        ? _studyProgramCtrl.text.trim()
        : (_selectedStudyProgram ?? '');
    final resolvedDepartment = _selectedDepartment == '__OTHER__'
        ? _departmentCtrl.text.trim()
        : (_selectedDepartment ?? '');

    final ok =
        await ref.read(authControllerProvider.notifier).submitGoogleRegistration(
              requestedRole: _selectedRole,
              fullName: _nameCtrl.text.trim(),
              identifierNumber: _idNumCtrl.text.trim(),
              phoneNumber: _phoneCtrl.text.trim(),
              universityName: _universityCtrl.text.trim(),
              faculty:
                  _selectedRole == UserRole.mahasiswa ? resolvedFaculty : null,
              studyProgram: _selectedRole == UserRole.mahasiswa
                  ? resolvedStudyProgram
                  : null,
              academicYear: _selectedRole == UserRole.mahasiswa
                  ? _selectedAcademicYear
                  : null,
              department:
                  _selectedRole == UserRole.dosen ? resolvedDepartment : null,
              cardImageBytes: _pickedCardBytes!,
              cardImageExtension: _pickedCardExt,
            );

    if (ok && mounted) {
      setState(() => _isEditingRejected = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pengajuan berhasil dikirim! Menunggu persetujuan Admin.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    await ref.read(authControllerProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  void _routeAuthenticatedUser(UserRole? role) {
    switch (role) {
      case UserRole.mahasiswa:
        context.go('/student/dashboard');
        break;
      case UserRole.dosen:
        context.go('/lecturer/dashboard');
        break;
      case UserRole.admin:
        context.go('/admin/dashboard');
        break;
      default:
        context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (!mounted || next.isLoading) return;
      if (next.isAuthenticated) {
        _routeAuthenticatedUser(next.role);
      } else if (!next.hasAuthSession) {
        context.go('/login');
      }
    });

    final auth = ref.watch(authControllerProvider);
    _prefillIfNeeded(auth);

    final req = auth.registrationRequest;
    final showStatusScreen = req != null && !_isEditingRejected;

    return DoubleBackExitScope(
      child: Scaffold(
        backgroundColor: AppColors.slate50,
      appBar: AppBar(
        title: Text(
          showStatusScreen
              ? 'Status Verifikasi Akun'
              : 'Daftar & Verifikasi Identitas',
          style: AppTheme.displayFont(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.slate900,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: auth.isLoading ? null : _handleLogout,
              icon: const Icon(Icons.logout_rounded, size: 17, color: AppColors.danger),
              label: const Text(
                'Keluar',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: showStatusScreen
                  ? _buildStatusView(auth, req)
                  : _buildFormView(auth),
            ),
          ),
        ),
      ),
      bottomNavigationBar: !showStatusScreen
          ? Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: AppButton(
                      label: 'Kirim Pengajuan ke Admin',
                      icon: Icons.arrow_forward_rounded,
                      isLoading: auth.isLoading,
                      isFullWidth: true,
                      onPressed: _handleSubmit,
                    ),
                  ),
                ),
              ),
            )
          : null,
      ),
    );
  }

  Widget _buildStatusView(AuthState auth, RegistrationRequest req) {
    final isRejected = req.status == RegistrationStatus.rejected;
    final isStudent = req.requestedRole == UserRole.mahasiswa;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isRejected
                      ? AppColors.dangerLight
                      : AppColors.warningLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isRejected
                      ? Icons.cancel_outlined
                      : Icons.hourglass_top_rounded,
                  size: 40,
                  color: isRejected ? AppColors.danger : AppColors.warning,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isRejected
                    ? 'Pengajuan Verifikasi Ditolak'
                    : 'Menunggu Persetujuan Admin',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isRejected
                    ? 'Admin menolak pengajuan Anda. Periksa catatan di bawah lalu ajukan ulang dengan data & foto kartu yang sesuai.'
                    : 'Admin sedang memeriksa Nama, ${isStudent ? 'NIM' : 'NIDN'}, dan foto ${isStudent ? 'KTM' : 'Kartu Dosen'} Anda untuk memastikan status keaktifan di universitas.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.slate600,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              if (isRejected &&
                  req.rejectionReason != null &&
                  req.rejectionReason!.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Alasan Penolakan Admin:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        req.rejectionReason!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.slate800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ringkasan Data Pengajuan',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slate900,
                ),
              ),
              const SizedBox(height: 12),
              _buildSummaryRow('Role', req.requestedRole.displayName),
              _buildSummaryRow('Nama Lengkap', req.fullName),
              _buildSummaryRow(
                isStudent ? 'NIM' : 'NIDN / NIP',
                req.identifierNumber,
              ),
              _buildSummaryRow('Email Google', req.email),
              if (req.universityName != null && req.universityName!.isNotEmpty)
                _buildSummaryRow('Universitas', req.universityName!),
              if (isStudent && req.studyProgram != null)
                _buildSummaryRow('Program Studi', req.studyProgram!),
              if (!isStudent && req.department != null)
                _buildSummaryRow('Departemen / Prodi', req.department!),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (isRejected)
          AppButton(
            label: 'Perbaiki Data & Ajukan Ulang',
            icon: Icons.edit_outlined,
            isFullWidth: true,
            onPressed: () {
              setState(() => _isEditingRejected = true);
            },
          )
        else
          AppButton(
            label: 'Cek Status Persetujuan',
            icon: Icons.refresh_rounded,
            isLoading: auth.isLoading,
            isFullWidth: true,
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).syncCurrentSession();
              if (mounted &&
                  !ref.read(authControllerProvider).isAuthenticated) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Status masih menunggu verifikasi Admin.'),
                  ),
                );
              }
            },
          ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: auth.isLoading ? null : _handleLogout,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Gunakan Akun Google Lain',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.slate700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.slate500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.slate800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormView(AuthState auth) {
    final isStudent = _selectedRole == UserRole.mahasiswa;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Terhubung dengan Google',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        auth.authEmail ?? '-',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 13, color: AppColors.success),
                      SizedBox(width: 4),
                      Text(
                        'Terverifikasi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (auth.errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                auth.errorMessage!,
                style: const TextStyle(fontSize: 12, color: AppColors.danger),
              ),
            ),
            const SizedBox(height: 14),
          ],

          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Daftar Sebagai Apa?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Khusus mahasiswa & dosen aktif. Pengajuan diverifikasi Admin sebelum akun aktif.',
                  style: TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildRoleOption(
                      role: UserRole.mahasiswa,
                      title: 'Mahasiswa',
                      subtitle: 'Verifikasi NIM & KTM',
                      icon: Icons.school_outlined,
                    ),
                    const SizedBox(width: 10),
                    _buildRoleOption(
                      role: UserRole.dosen,
                      title: 'Dosen',
                      subtitle: 'Verifikasi NIDN & Kartu',
                      icon: Icons.badge_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTextField(
                  label: 'Nama Lengkap (sesuai kartu)',
                  hint: 'Nama lengkap Anda',
                  controller: _nameCtrl,
                  validator: (val) =>
                      val == null || val.trim().length < 3
                          ? 'Nama lengkap minimal 3 karakter'
                          : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: isStudent ? 'NIM' : 'NIDN / NIP Dosen',
                  hint: isStudent ? 'Contoh: 25523027' : 'Contoh: 0515088201',
                  controller: _idNumCtrl,
                  validator: (val) =>
                      val == null || val.trim().length < 4
                          ? '${isStudent ? 'NIM' : 'NIDN / NIP'} wajib diisi'
                          : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Institusi / Universitas',
                  hint: 'Masukkan nama universitas / kampus',
                  controller: _universityCtrl,
                  prefixIcon: const Icon(
                    Icons.account_balance_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  validator: (val) =>
                      val == null || val.trim().length < 3
                          ? 'Nama universitas wajib diisi'
                          : null,
                ),
                const SizedBox(height: 14),
                if (isStudent) ...[
                  const Text(
                    'Fakultas',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedFaculty,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: [
                      ..._campusFacultiesAndPrograms.keys.map(
                        (fac) => DropdownMenuItem(
                          value: fac,
                          child: Text(
                            fac,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ),
                      const DropdownMenuItem(
                        value: '__OTHER__',
                        child: Text(
                          'Lainnya (Isi Manual)',
                          style: TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedFaculty = val;
                        if (val == '__OTHER__') {
                          _selectedStudyProgram = '__OTHER__';
                        } else {
                          final progs = _campusFacultiesAndPrograms[val] ?? [];
                          _selectedStudyProgram =
                              progs.isNotEmpty ? progs.first : '__OTHER__';
                        }
                      });
                    },
                  ),
                  if (_selectedFaculty == '__OTHER__') ...[
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Nama Fakultas',
                      hint: 'Masukkan nama fakultas Anda',
                      controller: _facultyCtrl,
                      validator: (val) =>
                          val == null || val.trim().isEmpty
                              ? 'Fakultas wajib diisi'
                              : null,
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Program Studi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: ValueKey('prog-$_selectedFaculty'),
                    initialValue: _selectedStudyProgram,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: [
                      ...(_campusFacultiesAndPrograms[_selectedFaculty] ?? [])
                          .map(
                        (prog) => DropdownMenuItem(
                          value: prog,
                          child: Text(
                            prog,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ),
                      const DropdownMenuItem(
                        value: '__OTHER__',
                        child: Text(
                          'Lainnya (Isi Manual)',
                          style: TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _selectedStudyProgram = val);
                    },
                  ),
                  if (_selectedStudyProgram == '__OTHER__') ...[
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Nama Program Studi',
                      hint: 'Masukkan program studi Anda',
                      controller: _studyProgramCtrl,
                      validator: (val) =>
                          val == null || val.trim().isEmpty
                              ? 'Program studi wajib diisi'
                              : null,
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Tahun Angkatan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAcademicYear,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: _recentAcademicYears
                        .map(
                          (year) => DropdownMenuItem(
                            value: year,
                            child: Text(
                              'Angkatan $year',
                              style: const TextStyle(fontSize: 13.5),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedAcademicYear = val);
                      }
                    },
                  ),
                ] else ...[
                  const Text(
                    'Departemen / Program Studi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.slate800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDepartment,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: [
                      ..._allDepartments.map(
                        (dept) => DropdownMenuItem(
                          value: dept,
                          child: Text(
                            dept,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ),
                      const DropdownMenuItem(
                        value: '__OTHER__',
                        child: Text(
                          'Lainnya (Isi Manual)',
                          style: TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _selectedDepartment = val);
                    },
                  ),
                  if (_selectedDepartment == '__OTHER__') ...[
                    const SizedBox(height: 10),
                    AppTextField(
                      label: 'Nama Departemen / Program Studi',
                      hint: 'Contoh: Informatika',
                      controller: _departmentCtrl,
                      validator: (val) =>
                          val == null || val.trim().isEmpty
                              ? 'Departemen / Prodi wajib diisi'
                              : null,
                    ),
                  ],
                ],
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Nomor WhatsApp (Opsional)',
                  hint: '08xxxxxxxxxx',
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 18),
                Text(
                  isStudent
                      ? 'Foto KTM (Kartu Tanda Mahasiswa)'
                      : 'Foto Kartu Dosen / Surat Tugas Mengajar',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isStudent
                      ? 'Pastikan Nama, NIM, dan identitas kampus pada KTM terlihat jelas (maks. 5 MB).'
                      : 'Pastikan Nama, NIDN/NIP, dan identitas Dosen terlihat jelas (maks. 5 MB).',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.slate500,
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: _pickCardImage,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.slate50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _pickedCardBytes != null
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    child: _pickedCardBytes != null
                        ? Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  _pickedCardBytes!,
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    size: 16,
                                    color: AppColors.success,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '$_pickedCardName (Ketuk untuk ganti)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              const Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 32,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isStudent
                                    ? 'Pilih Foto KTM'
                                    : 'Pilih Foto Kartu Dosen',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Format JPG, PNG, atau WEBP',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.slate400,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          if (_isEditingRejected) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => setState(() => _isEditingRejected = false),
              child: const Text('Kembali ke Status Pengajuan'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRoleOption({
    required UserRole role,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == role;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _selectedRole = role),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryLight : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected ? AppColors.primary : AppColors.slate500,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppColors.primary : AppColors.slate900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.slate500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
