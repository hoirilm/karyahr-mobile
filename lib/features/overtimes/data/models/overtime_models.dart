/// Model data Lembur (`/api/v1/overtimes`).
class OvertimeRequestItem {
  const OvertimeRequestItem({
    required this.id,
    required this.workDate,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.approvedMinutes,
    required this.reason,
    this.attachmentId,
    this.attachmentMime,
    this.attachmentName,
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
  final int? approvedMinutes;
  final String reason;
  final String? attachmentId;
  final String? attachmentMime;
  final String? attachmentName;
  final String status;
  final String? managerApproverName;
  final String? expectedManagerName;
  final String? hrApproverName;
  final String? decisionNote;

  bool get canCancel =>
      status == 'pending_manager' || status == 'pending_hr';

  bool get hasAttachment => attachmentId != null && attachmentId!.isNotEmpty;

  bool get isImageAttachment =>
      attachmentMime != null && attachmentMime!.startsWith('image/');

  bool get isPartiallyApproved =>
      approvedMinutes != null && approvedMinutes != durationMinutes;

  factory OvertimeRequestItem.fromJson(Map<String, dynamic> json) {
    return OvertimeRequestItem(
      id: _toInt(json['id']) ?? 0,
      workDate: (json['work_date'] ?? '').toString(),
      startTime: (json['start_time'] ?? '').toString(),
      endTime: (json['end_time'] ?? '').toString(),
      durationMinutes: _toInt(json['duration_minutes']) ?? 0,
      approvedMinutes: _toInt(json['approved_minutes']),
      reason: (json['reason'] ?? '').toString(),
      attachmentId: _toNullableString(json['attachment_id']),
      attachmentMime: _toNullableString(json['attachment_mime']),
      attachmentName: _toNullableString(json['attachment_name']),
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
