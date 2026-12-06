import 'user_role.dart';

enum RegistrationStatus {
  pending('PENDING', 'Menunggu Persetujuan'),
  approved('APPROVED', 'Disetujui'),
  rejected('REJECTED', 'Ditolak');

  final String dbValue;
  final String label;

  const RegistrationStatus(this.dbValue, this.label);

  static RegistrationStatus fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'APPROVED':
        return RegistrationStatus.approved;
      case 'REJECTED':
        return RegistrationStatus.rejected;
      default:
        return RegistrationStatus.pending;
    }
  }
}

class RegistrationRequest {
  final String id;
  final String userId;
  final String email;
  final UserRole requestedRole;
  final String fullName;
  final String identifierNumber;
  final String? phoneNumber;
  final String? universityName;
  final String? faculty;
  final String? studyProgram;
  final String? academicYear;
  final String? department;
  final String cardImagePath;
  final RegistrationStatus status;
  final String? rejectionReason;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Admin verification check flags (from get_registration_requests_for_admin RPC)
  final bool identifierExistsInProfiles;
  final String? existingProfileName;
  final String? existingProfileEmail;
  final UserRole? existingProfileRole;
  final bool emailExistsInProfiles;
  final bool duplicatePendingIdentifier;

  const RegistrationRequest({
    required this.id,
    required this.userId,
    required this.email,
    required this.requestedRole,
    required this.fullName,
    required this.identifierNumber,
    this.phoneNumber,
    this.universityName,
    this.faculty,
    this.studyProgram,
    this.academicYear,
    this.department,
    required this.cardImagePath,
    required this.status,
    this.rejectionReason,
    this.reviewedAt,
    required this.createdAt,
    required this.updatedAt,
    this.identifierExistsInProfiles = false,
    this.existingProfileName,
    this.existingProfileEmail,
    this.existingProfileRole,
    this.emailExistsInProfiles = false,
    this.duplicatePendingIdentifier = false,
  });

  bool get hasExistingConflict =>
      identifierExistsInProfiles ||
      emailExistsInProfiles ||
      duplicatePendingIdentifier;

  factory RegistrationRequest.fromJson(Map<String, dynamic> json) {
    return RegistrationRequest(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      email: json['email'] as String? ?? '',
      requestedRole: UserRole.fromString(json['requested_role'] as String?),
      fullName: json['full_name'] as String? ?? '',
      identifierNumber: json['identifier_number'] as String? ?? '',
      phoneNumber: json['phone_number'] as String?,
      universityName: json['university_name'] as String?,
      faculty: json['faculty'] as String?,
      studyProgram: json['study_program'] as String?,
      academicYear: json['academic_year'] as String?,
      department: json['department'] as String?,
      cardImagePath: json['card_image_path'] as String? ?? '',
      status: RegistrationStatus.fromString(json['status'] as String?),
      rejectionReason: json['rejection_reason'] as String?,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.tryParse(json['reviewed_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      identifierExistsInProfiles:
          json['identifier_exists_in_profiles'] as bool? ?? false,
      existingProfileName: json['existing_profile_name'] as String?,
      existingProfileEmail: json['existing_profile_email'] as String?,
      existingProfileRole: json['existing_profile_role'] != null
          ? UserRole.fromString(json['existing_profile_role'] as String?)
          : null,
      emailExistsInProfiles: json['email_exists_in_profiles'] as bool? ?? false,
      duplicatePendingIdentifier:
          json['duplicate_pending_identifier'] as bool? ?? false,
    );
  }
}
