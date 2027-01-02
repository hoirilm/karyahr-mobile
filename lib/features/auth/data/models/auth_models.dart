/// Model respons autentikasi KaryaHR API v1 (`/auth/login` dan `/auth/me`).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.avatarAttachmentId,
    required this.roles,
    required this.permissions,
    this.employee,
  });

  final int id;
  final String name;
  final String email;
  final String? avatarAttachmentId;
  final List<UserRole> roles;
  final UserPermissions permissions;
  final EmployeeInfo? employee;

  String get displayName =>
      (employee?.fullName.isNotEmpty ?? false) ? employee!.fullName : name;

  String get primaryRoleName => roles.isNotEmpty ? roles.first.name : 'Karyawan';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles
            .whereType<Map<String, dynamic>>()
            .map(UserRole.fromJson)
            .toList()
        : const <UserRole>[];

    final rawPermissions = json['permissions'];
    final permissions = rawPermissions is Map<String, dynamic>
        ? UserPermissions.fromJson(rawPermissions)
        : const UserPermissions();

    final rawEmployee = json['employee'];
    final employee = rawEmployee is Map<String, dynamic>
        ? EmployeeInfo.fromJson(rawEmployee)
        : null;

    return AuthUser(
      id: _toInt(json['id']) ?? 0,
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      avatarAttachmentId: _toNullableString(json['avatar_attachment_id']),
      roles: roles,
      permissions: permissions,
      employee: employee,
    );
  }
}

class UserRole {
  const UserRole({
    required this.slug,
    required this.name,
  });

  final String slug;
  final String name;

  factory UserRole.fromJson(Map<String, dynamic> json) {
    return UserRole(
      slug: (json['slug'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }
}

class UserPermissions {
  const UserPermissions({
    this.approveTeam = false,
    this.manageAttendance = false,
    this.manageReimbursements = false,
    this.viewCompensation = false,
  });

  final bool approveTeam;
  final bool manageAttendance;
  final bool manageReimbursements;
  final bool viewCompensation;

  factory UserPermissions.fromJson(Map<String, dynamic> json) {
    return UserPermissions(
      approveTeam: json['approve_team'] == true,
      manageAttendance: json['manage_attendance'] == true,
      manageReimbursements: json['manage_reimbursements'] == true,
      viewCompensation: json['view_compensation'] == true,
    );
  }
}

class WorkScheduleSummary {
  const WorkScheduleSummary({
    required this.name,
    required this.startTime,
    required this.endTime,
  });

  final String name;
  final String startTime;
  final String endTime;

  factory WorkScheduleSummary.fromJson(Map<String, dynamic> json) {
    return WorkScheduleSummary(
      name: (json['name'] ?? '').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
    );
  }
}

class EmployeeInfo {
  const EmployeeInfo({
    required this.publicId,
    required this.nip,
    required this.fullName,
    required this.workMode,
    this.employmentStatus,
    this.joinDate,
    this.contractEndDate,
    this.tenureLabel,
    this.workEmail,
    this.managerName,
    this.phone,
    this.address,
    this.ptkpStatus,
    this.taxMethod,
    this.nikMasked,
    this.npwpMasked,
    this.bankName,
    this.bankBranch,
    this.bankAccountMasked,
    this.bpjsKesActive,
    this.bpjsKesFaskes,
    this.bpjsTkActive,
    this.department,
    this.jobPosition,
    this.workSchedule,
    this.branch,
  });

  final String publicId;
  final String nip;
  final String fullName;
  final String workMode;
  final String? employmentStatus;
  final String? joinDate;
  final String? contractEndDate;
  final String? tenureLabel;
  final String? workEmail;
  final String? managerName;
  final String? phone;
  final String? address;
  final String? ptkpStatus;
  final String? taxMethod;
  final String? nikMasked;
  final String? npwpMasked;
  final String? bankName;
  final String? bankBranch;
  final String? bankAccountMasked;
  final bool? bpjsKesActive;
  final String? bpjsKesFaskes;
  final bool? bpjsTkActive;
  final String? department;
  final String? jobPosition;
  final WorkScheduleSummary? workSchedule;
  final BranchInfo? branch;

  String? get employmentStatusLabel => switch (employmentStatus) {
        'pkwtt' => 'Tetap (PKWTT)',
        'pkwt' => 'Kontrak (PKWT)',
        'probation' => 'Masa Percobaan',
        'internship' => 'Magang',
        'freelance' => 'Freelance',
        null => null,
        _ => employmentStatus!.toUpperCase(),
      };

  String? get taxMethodLabel => switch (taxMethod) {
        'gross' => 'Gross',
        'gross_up' => 'Gross Up',
        'nett' => 'Nett',
        null => null,
        _ => taxMethod!.toUpperCase(),
      };

  bool get hasPrivateDetails =>
      phone != null ||
      address != null ||
      ptkpStatus != null ||
      nikMasked != null ||
      npwpMasked != null ||
      bankName != null ||
      bpjsKesActive != null ||
      bpjsTkActive != null;

  factory EmployeeInfo.fromJson(Map<String, dynamic> json) {
    final rawBranch = json['branch'];
    final rawSchedule = json['work_schedule'];
    return EmployeeInfo(
      publicId: (json['public_id'] ?? '').toString(),
      nip: (json['nip'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      workMode: (json['work_mode'] ?? 'wfo').toString(),
      employmentStatus: _toNullableString(json['employment_status']),
      joinDate: _toNullableString(json['join_date']),
      contractEndDate: _toNullableString(json['contract_end_date']),
      tenureLabel: _toNullableString(json['tenure_label']),
      workEmail: _toNullableString(json['work_email']),
      managerName: _toNullableString(json['manager_name']),
      phone: _toNullableString(json['phone']),
      address: _toNullableString(json['address']),
      ptkpStatus: _toNullableString(json['ptkp_status']),
      taxMethod: _toNullableString(json['tax_method']),
      nikMasked: _toNullableString(json['nik_masked']),
      npwpMasked: _toNullableString(json['npwp_masked']),
      bankName: _toNullableString(json['bank_name']),
      bankBranch: _toNullableString(json['bank_branch']),
      bankAccountMasked: _toNullableString(json['bank_account_masked']),
      bpjsKesActive: json['bpjs_kes_active'] is bool
          ? json['bpjs_kes_active'] as bool
          : null,
      bpjsKesFaskes: _toNullableString(json['bpjs_kes_faskes']),
      bpjsTkActive: json['bpjs_tk_active'] is bool
          ? json['bpjs_tk_active'] as bool
          : null,
      department: _toNullableString(json['department']),
      jobPosition: _toNullableString(json['job_position']),
      workSchedule: rawSchedule is Map<String, dynamic>
          ? WorkScheduleSummary.fromJson(rawSchedule)
          : null,
      branch: rawBranch is Map<String, dynamic>
          ? BranchInfo.fromJson(rawBranch)
          : null,
    );
  }
}

class BranchInfo {
  const BranchInfo({
    required this.id,
    required this.code,
    required this.name,
    required this.timezone,
    this.latitude,
    this.longitude,
    this.geofenceRadiusM = 0,
    this.requireSelfieWfo = false,
    this.requireSelfieWfa = false,
  });

  final int id;
  final String code;
  final String name;
  final String timezone;
  final double? latitude;
  final double? longitude;
  final int geofenceRadiusM;
  final bool requireSelfieWfo;
  final bool requireSelfieWfa;

  factory BranchInfo.fromJson(Map<String, dynamic> json) {
    return BranchInfo(
      id: _toInt(json['id']) ?? 0,
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      timezone: (json['timezone'] ?? 'Asia/Jakarta').toString(),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      geofenceRadiusM: _toInt(json['geofence_radius_m']) ?? 0,
      requireSelfieWfo: json['require_selfie_wfo'] == true,
      requireSelfieWfa: json['require_selfie_wfa'] == true,
    );
  }
}

class LoginResponse {
  const LoginResponse({
    required this.token,
    required this.tokenType,
    required this.user,
    this.expiresAt,
  });

  final String token;
  final String tokenType;
  final DateTime? expiresAt;
  final AuthUser user;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final expiresRaw = _toNullableString(json['expires_at']);
    final userRaw = json['user'];
    return LoginResponse(
      token: (json['token'] ?? '').toString(),
      tokenType: (json['token_type'] ?? 'Bearer').toString(),
      expiresAt: expiresRaw != null ? DateTime.tryParse(expiresRaw) : null,
      user: userRaw is Map<String, dynamic>
          ? AuthUser.fromJson(userRaw)
          : throw const FormatException('Payload user tidak ditemukan.'),
    );
  }
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
