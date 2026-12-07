import 'user_role.dart';

class UserProfile {
  final String id;
  final UserRole role;
  final String fullName;
  final String identifierNumber; // NIM atau NIDN
  final String email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? faculty;
  final String? studyProgram;
  final String? academicYear;
  final String? department;

  UserProfile({
    required this.id,
    required this.role,
    required this.fullName,
    required this.identifierNumber,
    required this.email,
    this.phoneNumber,
    this.avatarUrl,
    this.faculty,
    this.studyProgram,
    this.academicYear,
    this.department,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final studentData = json['students'];
    Map<String, dynamic>? studentMap;
    if (studentData is List && studentData.isNotEmpty) {
      studentMap = studentData.first as Map<String, dynamic>?;
    } else if (studentData is Map<String, dynamic>) {
      studentMap = studentData;
    }

    final lecturerData = json['lecturers'];
    Map<String, dynamic>? lecturerMap;
    if (lecturerData is List && lecturerData.isNotEmpty) {
      lecturerMap = lecturerData.first as Map<String, dynamic>?;
    } else if (lecturerData is Map<String, dynamic>) {
      lecturerMap = lecturerData;
    }

    return UserProfile(
      id: json['id'] as String,
      role: UserRole.fromString(json['role'] as String?),
      fullName: json['full_name'] as String? ?? 'Pengguna',
      identifierNumber: json['identifier_number'] as String? ?? '-',
      email: json['email'] as String? ?? '',
      phoneNumber: json['phone_number'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      faculty: studentMap?['faculty'] as String? ?? json['faculty'] as String?,
      studyProgram:
          studentMap?['study_program'] as String? ?? json['study_program'] as String?,
      academicYear: studentMap?['academic_year'] as String?,
      department: lecturerMap?['department'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role.name,
      'full_name': fullName,
      'identifier_number': identifierNumber,
      'email': email,
      'phone_number': phoneNumber,
      'avatar_url': avatarUrl,
    };
  }
}
