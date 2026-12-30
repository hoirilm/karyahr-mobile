/// Model data Lembur (`/api/v1/overtimes`).
class OvertimeRequestItem {
  const OvertimeRequestItem({
    required this.id,
    required this.workDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.reason,
    required this.status,
    this.managerApproverName,
    this.expectedManagerName,
    this.hrApproverName,
    this.decisionNote,
  });

  final int id;
  final String workDate;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final String reason;
  final String status;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String? hrApproverName;
  final String? decisionNote;

  bool get canCancel =>
      status == 'pending_manager' || status == 'pending_hr';

  factory OvertimeRequestItem.fromJson(Map<String, dynamic> json) {
    return OvertimeRequestItem(
      id: _toInt(json['id']) ?? 0,
      workDate: (json['work_date'] ?? '').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      durationMinutes: _toInt(json['duration_minutes']) ?? 0,
      reason: (json['reason'] ?? '').toString(),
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

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
