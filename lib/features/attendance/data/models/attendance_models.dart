/// Model data absensi KaryaHR API v1 (`/api/v1/attendance/*`).
class AttendanceTodayResponse {
  const AttendanceTodayResponse({
    required this.serverNowRaw,
    required this.today,
    required this.timezone,
    this.schedule,
    this.record,
    required this.fetchedAtUtc,
  });

  final String serverNowRaw;
  final String today;
  final String timezone;
  final AttendanceSchedule? schedule;
  final AttendanceRecord? record;

  /// Waktu lokal perangkat (UTC) saat respons diterima, untuk menjaga jam
  /// berjalan akurat sesuai offset server.
  final DateTime fetchedAtUtc;

  DateTime? get serverNowUtc => DateTime.tryParse(serverNowRaw)?.toUtc();

  factory AttendanceTodayResponse.fromJson(Map<String, dynamic> json) {
    final rawSchedule = json['schedule'];
    final rawRecord = json['record'];
    return AttendanceTodayResponse(
      serverNowRaw: (json['server_now'] ?? '').toString(),
      today: (json['today'] ?? '').toString(),
      timezone: (json['timezone'] ?? 'Asia/Jakarta').toString(),
      schedule: rawSchedule is Map<String, dynamic>
          ? AttendanceSchedule.fromJson(rawSchedule)
          : null,
      record: rawRecord is Map<String, dynamic>
          ? AttendanceRecord.fromJson(rawRecord)
          : null,
      fetchedAtUtc: DateTime.now().toUtc(),
    );
  }
}

class AttendanceSchedule {
  const AttendanceSchedule({
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.lateGraceMinutes,
    required this.workDays,
  });

  final String name;
  final String startTime;
  final String endTime;
  final int lateGraceMinutes;
  final List<int> workDays;

  factory AttendanceSchedule.fromJson(Map<String, dynamic> json) {
    final rawDays = json['work_days'];
    final days = rawDays is List
        ? rawDays.map(_toInt).whereType<int>().toList()
        : const <int>[];
    return AttendanceSchedule(
      name: (json['name'] ?? 'Reguler').toString(),
      startTime: (json['start_time'] ?? '08:00').toString(),
      endTime: (json['end_time'] ?? '17:00').toString(),
      lateGraceMinutes: _toInt(json['late_grace_minutes']) ?? 0,
      workDays: days,
    );
  }
}

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.workDate,
    required this.workMode,
    required this.status,
    this.clockInAt,
    this.clockInSource,
    this.clockInDistanceM,
    this.clockInSelfieId,
    this.clockInSelfieUrl,
    this.clockOutAt,
    this.clockOutSource,
    this.clockOutDistanceM,
    this.clockOutSelfieId,
    this.clockOutSelfieUrl,
    this.lateMinutes = 0,
    this.earlyLeaveMinutes = 0,
    this.workMinutes = 0,
    this.needsReview = false,
    this.notes,
  });

  final int id;
  final String workDate;
  final String workMode;
  final String status;
  final String? clockInAt;
  final String? clockInSource;
  final int? clockInDistanceM;

  /// Temporary signed URL (TTL 15 menit) — **jangan** disimpan ke storage persisten.
  final String? clockInSelfieId;
  final String? clockInSelfieUrl;
  final String? clockOutAt;
  final String? clockOutSource;
  final int? clockOutDistanceM;

  /// Temporary signed URL (TTL 15 menit) — **jangan** disimpan ke storage persisten.
  final String? clockOutSelfieId;
  final String? clockOutSelfieUrl;
  final int lateMinutes;
  final int earlyLeaveMinutes;
  final int workMinutes;
  final bool needsReview;
  final String? notes;

  bool get hasClockedIn => clockInAt != null && clockInAt!.isNotEmpty;
  bool get hasClockedOut => clockOutAt != null && clockOutAt!.isNotEmpty;
  bool get isCompleted => hasClockedIn && hasClockedOut;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: _toInt(json['id']) ?? 0,
      workDate: (json['work_date'] ?? '').toString(),
      workMode: (json['work_mode'] ?? 'wfo').toString(),
      status: (json['status'] ?? 'present').toString(),
      clockInAt: _toNullableString(json['clock_in_at']),
      clockInSource: _toNullableString(json['clock_in_source']),
      clockInDistanceM: _toInt(json['clock_in_distance_m']),
      clockInSelfieId: _toNullableString(json['clock_in_selfie_id']),
      clockInSelfieUrl: _toNullableString(json['clock_in_selfie_url']),
      clockOutAt: _toNullableString(json['clock_out_at']),
      clockOutSource: _toNullableString(json['clock_out_source']),
      clockOutDistanceM: _toInt(json['clock_out_distance_m']),
      clockOutSelfieId: _toNullableString(json['clock_out_selfie_id']),
      clockOutSelfieUrl: _toNullableString(json['clock_out_selfie_url']),
      lateMinutes: _toInt(json['late_minutes']) ?? 0,
      earlyLeaveMinutes: _toInt(json['early_leave_minutes']) ?? 0,
      workMinutes: _toInt(json['work_minutes']) ?? 0,
      needsReview: json['needs_review'] == true,
      notes: _toNullableString(json['notes']),
    );
  }
}

class AttendanceHistoryResponse {
  const AttendanceHistoryResponse({
    required this.month,
    required this.records,
  });

  final String month;
  final List<AttendanceRecord> records;

  int get presentCount =>
      records.where((r) => r.status == 'present').length;
  int get lateCount => records.where((r) => r.status == 'late').length;
  int get wfaCount => records.where((r) => r.status == 'wfa').length;
  int get reviewCount => records.where((r) => r.needsReview).length;
  int get totalWorkMinutes =>
      records.fold(0, (sum, r) => sum + r.workMinutes);

  factory AttendanceHistoryResponse.fromJson(Map<String, dynamic> json) {
    final rawRecords = json['records'];
    final records = rawRecords is List
        ? rawRecords
            .whereType<Map<String, dynamic>>()
            .map(AttendanceRecord.fromJson)
            .toList()
        : const <AttendanceRecord>[];
    return AttendanceHistoryResponse(
      month: (json['month'] ?? '').toString(),
      records: records,
    );
  }
}

class ClockActionResult {
  const ClockActionResult({
    required this.message,
    required this.record,
  });

  final String message;
  final AttendanceRecord record;
}

class ClockLocationSnapshot {
  const ClockLocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.isMocked,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final bool isMocked;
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
