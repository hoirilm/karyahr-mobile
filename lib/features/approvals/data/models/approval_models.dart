/// Model antrean Persetujuan Tim (MSS) — `/api/v1/approvals`.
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
    this.branchCode,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.daysCount,
    required this.reason,
    this.attachmentUrl,
    required this.status,
  });

  final int id;
  final String employeeName;
  final String? branchCode;
  final String leaveType;
  final String startDate;
  final String endDate;
  final double daysCount;
  final String reason;
  final String? attachmentUrl;
  final String status;

  factory LeaveApprovalItem.fromJson(Map<String, dynamic> json) {
    return LeaveApprovalItem(
      id: _toInt(json['id']) ?? 0,
      employeeName: (json['employee_name'] ?? 'Karyawan').toString(),
      branchCode: _toNullableString(json['branch_code']),
      leaveType: (json['leave_type'] ?? 'Cuti/Izin').toString(),
      startDate: (json['start_date'] ?? '').toString(),
      endDate: (json['end_date'] ?? '').toString(),
      daysCount: _toDouble(json['days_count']),
      reason: (json['reason'] ?? '').toString(),
      attachmentUrl: _toNullableString(json['attachment_url']),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class OvertimeApprovalItem {
  const OvertimeApprovalItem({
    required this.id,
    required this.employeeName,
    this.branchCode,
    required this.workDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.reason,
    required this.status,
  });

  final int id;
  final String employeeName;
  final String? branchCode;
  final String workDate;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final String reason;
  final String status;

  factory OvertimeApprovalItem.fromJson(Map<String, dynamic> json) {
    return OvertimeApprovalItem(
      id: _toInt(json['id']) ?? 0,
      employeeName: (json['employee_name'] ?? 'Karyawan').toString(),
      branchCode: _toNullableString(json['branch_code']),
      workDate: (json['work_date'] ?? '').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      durationMinutes: _toInt(json['duration_minutes']) ?? 0,
      reason: (json['reason'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
    );
  }
}

class ReimbursementApprovalItem {
  const ReimbursementApprovalItem({
    required this.publicId,
    required this.employeeName,
    this.branchCode,
    required this.category,
    required this.merchant,
    required this.transactionDate,
    required this.amount,
    required this.description,
    this.receiptUrl,
    required this.status,
  });

  final String publicId;
  final String employeeName;
  final String? branchCode;
  final String category;
  final String merchant;
  final String transactionDate;
  final int amount;
  final String description;
  final String? receiptUrl;
  final String status;

  factory ReimbursementApprovalItem.fromJson(Map<String, dynamic> json) {
    return ReimbursementApprovalItem(
      publicId: (json['public_id'] ?? '').toString(),
      employeeName: (json['employee_name'] ?? 'Karyawan').toString(),
      branchCode: _toNullableString(json['branch_code']),
      category: (json['category'] ?? 'Reimbursement').toString(),
      merchant: (json['merchant'] ?? '').toString(),
      transactionDate: (json['transaction_date'] ?? '').toString(),
      amount: _toInt(json['amount']) ?? 0,
      description: (json['description'] ?? '').toString(),
      receiptUrl: _toNullableString(json['receipt_url']),
      status: (json['status'] ?? '').toString(),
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
