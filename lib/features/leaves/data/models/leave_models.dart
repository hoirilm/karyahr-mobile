/// Model data Cuti & Izin (`/api/v1/leaves`).
class LeavesOverview {
  const LeavesOverview({
    this.balance,
    required this.leaveTypes,
    required this.delegates,
    required this.requests,
  });

  final LeaveBalance? balance;
  final List<LeaveTypeItem> leaveTypes;
  final List<DelegateEmployee> delegates;
  final List<LeaveRequestItem> requests;

  factory LeavesOverview.fromJson(Map<String, dynamic> json) {
    final rawBalance = json['balance'];
    final rawTypes = json['leave_types'];
    final rawDelegates = json['delegates'];
    final rawRequests = json['requests'];

    return LeavesOverview(
      balance: rawBalance is Map<String, dynamic>
          ? LeaveBalance.fromJson(rawBalance)
          : null,
      leaveTypes: rawTypes is List
          ? rawTypes
              .whereType<Map<String, dynamic>>()
              .map(LeaveTypeItem.fromJson)
              .toList()
          : const [],
      delegates: rawDelegates is List
          ? rawDelegates
              .whereType<Map<String, dynamic>>()
              .map(DelegateEmployee.fromJson)
              .toList()
          : const [],
      requests: rawRequests is List
          ? rawRequests
              .whereType<Map<String, dynamic>>()
              .map(LeaveRequestItem.fromJson)
              .toList()
          : const [],
    );
  }
}

class LeaveBalance {
  const LeaveBalance({
    required this.leaveType,
    required this.year,
    required this.quotaDays,
    required this.carryOver,
    required this.usedDays,
    required this.remainingDays,
  });

  final String leaveType;
  final int year;
  final double quotaDays;
  final double carryOver;
  final double usedDays;
  final double remainingDays;

  double get totalAvailable => quotaDays + carryOver;

  factory LeaveBalance.fromJson(Map<String, dynamic> json) {
    return LeaveBalance(
      leaveType: (json['leave_type'] ?? 'Cuti Tahunan').toString(),
      year: _toInt(json['year']) ?? DateTime.now().year,
      quotaDays: _toDouble(json['quota_days']),
      carryOver: _toDouble(json['carry_over']),
      usedDays: _toDouble(json['used_days']),
      remainingDays: _toDouble(json['remaining_days']),
    );
  }
}

class LeaveTypeItem {
  const LeaveTypeItem({
    required this.id,
    required this.code,
    required this.name,
    required this.defaultQuotaDays,
    required this.deductsAnnual,
    required this.isPaid,
    required this.requiresAttachment,
  });

  final int id;
  final String code;
  final String name;
  final double defaultQuotaDays;
  final bool deductsAnnual;
  final bool isPaid;
  final bool requiresAttachment;

  factory LeaveTypeItem.fromJson(Map<String, dynamic> json) {
    return LeaveTypeItem(
      id: _toInt(json['id']) ?? 0,
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      defaultQuotaDays: _toDouble(json['default_quota_days']),
      deductsAnnual: json['deducts_annual'] == true,
      isPaid: json['is_paid'] == true,
      requiresAttachment: json['requires_attachment'] == true,
    );
  }
}

class DelegateEmployee {
  const DelegateEmployee({
    required this.id,
    required this.nip,
    required this.fullName,
  });

  final int id;
  final String nip;
  final String fullName;

  factory DelegateEmployee.fromJson(Map<String, dynamic> json) {
    return DelegateEmployee(
      id: _toInt(json['id']) ?? 0,
      nip: (json['nip'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
    );
  }
}

class LeaveRequestItem {
  const LeaveRequestItem({
    required this.id,
    required this.leaveTypeName,
    required this.startDate,
    required this.endDate,
    required this.daysCount,
    required this.reason,
    this.delegateName,
    this.attachmentId,
    this.attachmentMime,
    this.attachmentName,
    this.attachmentUrl,
    required this.status,
    this.managerApproverName,
    this.expectedManagerName,
    this.hrApproverName,
    this.decisionNote,
  });

  final int id;
  final String leaveTypeName;
  final String startDate;
  final String endDate;
  final double daysCount;
  final String reason;
  final String? delegateName;

  /// Temporary signed URL (TTL 15 menit) — **jangan** disimpan ke storage persisten.
  final String? attachmentId;
  final String? attachmentMime;
  final String? attachmentName;
  final String? attachmentUrl;
  final String status;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String? hrApproverName;
  final String? decisionNote;

  bool get hasAttachment =>
      (attachmentId != null && attachmentId!.isNotEmpty) ||
      attachmentUrl != null;

  bool get isImageAttachment =>
      attachmentMime != null && attachmentMime!.startsWith('image/');

  bool get canCancel =>
      status == 'pending_manager' || status == 'pending_hr';

  factory LeaveRequestItem.fromJson(Map<String, dynamic> json) {
    return LeaveRequestItem(
      id: _toInt(json['id']) ?? 0,
      leaveTypeName: (json['leave_type_name'] ?? 'Cuti/Izin').toString(),
      startDate: (json['start_date'] ?? '').toString(),
      endDate: (json['end_date'] ?? '').toString(),
      daysCount: _toDouble(json['days_count']),
      reason: (json['reason'] ?? '').toString(),
      delegateName: _toNullableString(json['delegate_name']),
      attachmentId: _toNullableString(json['attachment_id']),
      attachmentMime: _toNullableString(json['attachment_mime']),
      attachmentName: _toNullableString(json['attachment_name']),
      attachmentUrl: _toNullableString(json['attachment_url']),
      status: (json['status'] ?? '').toString(),
      managerApproverName: _toNullableString(json['manager_approver_name']),
      expectedManagerName: _toNullableString(json['expected_manager_name']),
      hrApproverName: _toNullableString(json['hr_approver_name']),
      decisionNote: _toNullableString(json['decision_note']),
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
