/// Model antrean Persetujuan Tim (MSS) & data verifikasi — `/api/v1/approvals`.
class ApprovalsQueue {
  const ApprovalsQueue({
    required this.leaves,
    required this.overtimes,
    required this.reimbursements,
  });

  final List<LeaveApprovalItem> leaves;
  final List<OvertimeApprovalItem> overtimes;
  final List<ReimbursementApprovalItem> reimbursements;

  int get totalCount =>
      leaves.length + overtimes.length + reimbursements.length;

  bool get isEmpty => totalCount == 0;

  factory ApprovalsQueue.fromJson(Map<String, dynamic> json) {
    final rawLeaves = json['leaves'];
    final rawOvertimes = json['overtimes'];
    final rawReimbursements = json['reimbursements'];

    return ApprovalsQueue(
      leaves: rawLeaves is List
          ? rawLeaves
              .whereType<Map<String, dynamic>>()
              .map(LeaveApprovalItem.fromJson)
              .toList()
          : const [],
      overtimes: rawOvertimes is List
          ? rawOvertimes
              .whereType<Map<String, dynamic>>()
              .map(OvertimeApprovalItem.fromJson)
              .toList()
          : const [],
      reimbursements: rawReimbursements is List
          ? rawReimbursements
              .whereType<Map<String, dynamic>>()
              .map(ReimbursementApprovalItem.fromJson)
              .toList()
          : const [],
    );
  }
}

class LeaveApprovalItem {
  const LeaveApprovalItem({
    required this.id,
    required this.employeeName,
    this.employeeNip,
    this.branchCode,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.daysCount,
    required this.reason,
    this.managerApproverName,
    this.expectedManagerName,
    this.attachmentId,
    this.attachmentMime,
    this.attachmentName,
    this.attachmentUrl,
    required this.status,
  });

  final int id;
  final String employeeName;
  final String? employeeNip;
  final String? branchCode;
  final String leaveType;
  final String startDate;
  final String endDate;
  final double daysCount;
  final String reason;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String? attachmentId;
  final String? attachmentMime;
  final String? attachmentName;
  final String? attachmentUrl;
  final String status;

  bool get hasAttachment =>
      (attachmentId != null && attachmentId!.isNotEmpty) ||
      attachmentUrl != null;

  bool get isImageAttachment =>
      attachmentMime != null && attachmentMime!.startsWith('image/');

  factory LeaveApprovalItem.fromJson(Map<String, dynamic> json) {
    return LeaveApprovalItem(
      id: _toInt(json['id']) ?? 0,
      employeeName: (json['employee_name'] ?? 'Karyawan').toString(),
      employeeNip: _toNullableString(json['employee_nip']),
      branchCode: _toNullableString(json['branch_code']),
      leaveType: (json['leave_type'] ?? 'Cuti/Izin').toString(),
      startDate: (json['start_date'] ?? '').toString(),
      endDate: (json['end_date'] ?? '').toString(),
      daysCount: _toDouble(json['days_count']),
      reason: (json['reason'] ?? '').toString(),
      managerApproverName: _toNullableString(json['manager_approver_name']),
      expectedManagerName: _toNullableString(json['expected_manager_name']),
      attachmentId: _toNullableString(json['attachment_id']),
      attachmentMime: _toNullableString(json['attachment_mime']),
      attachmentName: _toNullableString(json['attachment_name']),
      attachmentUrl: _toNullableString(json['attachment_url']),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class OvertimeScheduleSnapshot {
  const OvertimeScheduleSnapshot({
    required this.name,
    required this.startTime,
    required this.endTime,
  });

  final String name;
  final String startTime;
  final String endTime;

  factory OvertimeScheduleSnapshot.fromJson(Map<String, dynamic> json) {
    return OvertimeScheduleSnapshot(
      name: (json['name'] ?? 'Reguler').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
    );
  }
}

class OvertimeAttendanceSnapshot {
  const OvertimeAttendanceSnapshot({
    required this.status,
    required this.workMode,
    this.clockInAt,
    this.clockOutAt,
    required this.workMinutes,
    required this.needsReview,
  });

  final String status;
  final String workMode;
  final String? clockInAt;
  final String? clockOutAt;
  final int workMinutes;
  final bool needsReview;

  bool get hasClockIn => clockInAt != null && clockInAt!.isNotEmpty;
  bool get hasClockOut => clockOutAt != null && clockOutAt!.isNotEmpty;

  factory OvertimeAttendanceSnapshot.fromJson(Map<String, dynamic> json) {
    return OvertimeAttendanceSnapshot(
      status: (json['status'] ?? '').toString(),
      workMode: (json['work_mode'] ?? 'wfo').toString(),
      clockInAt: _toNullableString(json['clock_in_at']),
      clockOutAt: _toNullableString(json['clock_out_at']),
      workMinutes: _toInt(json['work_minutes']) ?? 0,
      needsReview: json['needs_review'] == true,
    );
  }
}

class OvertimeApprovalItem {
  const OvertimeApprovalItem({
    required this.id,
    required this.employeeName,
    this.employeeNip,
    this.branchCode,
    this.timezone = 'Asia/Jakarta',
    required this.workDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.approvedMinutes,
    required this.reason,
    this.attachmentId,
    this.attachmentMime,
    this.attachmentName,
    this.managerApproverName,
    this.expectedManagerName,
    required this.status,
    this.schedule,
    this.attendanceRecord,
  });

  final int id;
  final String employeeName;
  final String? employeeNip;
  final String? branchCode;
  final String timezone;
  final String workDate;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final int? approvedMinutes;
  final String reason;
  final String? attachmentId;
  final String? attachmentMime;
  final String? attachmentName;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String status;
  final OvertimeScheduleSnapshot? schedule;
  final OvertimeAttendanceSnapshot? attendanceRecord;

  bool get hasAttachment => attachmentId != null && attachmentId!.isNotEmpty;

  bool get isImageAttachment =>
      attachmentMime != null && attachmentMime!.startsWith('image/');

  factory OvertimeApprovalItem.fromJson(Map<String, dynamic> json) {
    final rawSchedule = json['schedule'];
    final rawAttendance = json['attendance_record'];

    return OvertimeApprovalItem(
      id: _toInt(json['id']) ?? 0,
      employeeName: (json['employee_name'] ?? 'Karyawan').toString(),
      employeeNip: _toNullableString(json['employee_nip']),
      branchCode: _toNullableString(json['branch_code']),
      timezone: _toNullableString(json['timezone']) ?? 'Asia/Jakarta',
      workDate: (json['work_date'] ?? '').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      durationMinutes: _toInt(json['duration_minutes']) ?? 0,
      approvedMinutes: _toInt(json['approved_minutes']),
      reason: (json['reason'] ?? '').toString(),
      attachmentId: _toNullableString(json['attachment_id']),
      attachmentMime: _toNullableString(json['attachment_mime']),
      attachmentName: _toNullableString(json['attachment_name']),
      managerApproverName: _toNullableString(json['manager_approver_name']),
      expectedManagerName: _toNullableString(json['expected_manager_name']),
      status: (json['status'] ?? '').toString(),
      schedule: rawSchedule is Map<String, dynamic>
          ? OvertimeScheduleSnapshot.fromJson(rawSchedule)
          : null,
      attendanceRecord: rawAttendance is Map<String, dynamic>
          ? OvertimeAttendanceSnapshot.fromJson(rawAttendance)
          : null,
    );
  }
}

class ReimbursementPlafonSnapshot {
  const ReimbursementPlafonSnapshot({
    required this.monthlyUsed,
    this.monthlyLimit,
    required this.annualUsed,
    this.annualLimit,
    required this.exceedsMonthlyLimit,
    required this.exceedsAnnualLimit,
  });

  final int monthlyUsed;
  final int? monthlyLimit;
  final int annualUsed;
  final int? annualLimit;
  final bool exceedsMonthlyLimit;
  final bool exceedsAnnualLimit;

  bool get exceedsAnyLimit => exceedsMonthlyLimit || exceedsAnnualLimit;

  double? get monthlyProgress =>
      (monthlyLimit != null && monthlyLimit! > 0)
          ? (monthlyUsed / monthlyLimit!).clamp(0.0, 1.0)
          : null;

  double? get annualProgress =>
      (annualLimit != null && annualLimit! > 0)
          ? (annualUsed / annualLimit!).clamp(0.0, 1.0)
          : null;

  factory ReimbursementPlafonSnapshot.fromJson(Map<String, dynamic> json) {
    return ReimbursementPlafonSnapshot(
      monthlyUsed: _toInt(json['monthly_used']) ?? 0,
      monthlyLimit: _toInt(json['monthly_limit']),
      annualUsed: _toInt(json['annual_used']) ?? 0,
      annualLimit: _toInt(json['annual_limit']),
      exceedsMonthlyLimit: json['exceeds_monthly_limit'] == true,
      exceedsAnnualLimit: json['exceeds_annual_limit'] == true,
    );
  }
}

class ReimbursementApprovalItem {
  const ReimbursementApprovalItem({
    required this.publicId,
    required this.employeeName,
    this.employeeNip,
    this.branchCode,
    required this.category,
    this.requiresReceipt = false,
    this.isTaxable = false,
    required this.merchant,
    required this.transactionDate,
    required this.amount,
    required this.description,
    this.payoutMethod,
    this.managerApproverName,
    this.expectedManagerName,
    this.receiptId,
    this.receiptMime,
    this.receiptName,
    this.receiptUrl,
    required this.status,
    this.plafon,
  });

  final String publicId;
  final String employeeName;
  final String? employeeNip;
  final String? branchCode;
  final String category;
  final bool requiresReceipt;
  final bool isTaxable;
  final String merchant;
  final String transactionDate;
  final int amount;
  final String description;
  final String? payoutMethod;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String? receiptId;
  final String? receiptMime;
  final String? receiptName;
  final String? receiptUrl;
  final String status;
  final ReimbursementPlafonSnapshot? plafon;

  bool get hasReceipt =>
      (receiptId != null && receiptId!.isNotEmpty) || receiptUrl != null;

  bool get isImageReceipt =>
      receiptMime != null && receiptMime!.startsWith('image/');

  String get payoutMethodLabel => switch (payoutMethod) {
        'payroll' => 'Gabung Gaji',
        'separate' => 'Transfer Terpisah',
        _ => 'Belum Ditentukan',
      };

  factory ReimbursementApprovalItem.fromJson(Map<String, dynamic> json) {
    final rawPlafon = json['plafon'];
    return ReimbursementApprovalItem(
      publicId: (json['public_id'] ?? '').toString(),
      employeeName: (json['employee_name'] ?? 'Karyawan').toString(),
      employeeNip: _toNullableString(json['employee_nip']),
      branchCode: _toNullableString(json['branch_code']),
      category: (json['category'] ?? 'Reimbursement').toString(),
      requiresReceipt: json['requires_receipt'] == true,
      isTaxable: json['is_taxable'] == true,
      merchant: (json['merchant'] ?? '').toString(),
      transactionDate: (json['transaction_date'] ?? '').toString(),
      amount: _toInt(json['amount']) ?? 0,
      description: (json['description'] ?? '').toString(),
      payoutMethod: _toNullableString(json['payout_method']),
      managerApproverName: _toNullableString(json['manager_approver_name']),
      expectedManagerName: _toNullableString(json['expected_manager_name']),
      receiptId: _toNullableString(json['receipt_id']),
      receiptMime: _toNullableString(json['receipt_mime']),
      receiptName: _toNullableString(json['receipt_name']),
      receiptUrl: _toNullableString(json['receipt_url']),
      status: (json['status'] ?? '').toString(),
      plafon: rawPlafon is Map<String, dynamic>
          ? ReimbursementPlafonSnapshot.fromJson(rawPlafon)
          : null,
    );
  }
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double _toDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
