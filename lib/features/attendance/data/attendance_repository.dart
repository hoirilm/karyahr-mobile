import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/attendance_models.dart';

/// Repository absensi terhubung ke `/api/v1/attendance/*`.
///
/// Tidak menyimpan cache PII atau signed URL selfie ke storage persisten.
class AttendanceRepository {
  AttendanceRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<AttendanceTodayResponse> getToday() async {
    final response = await _apiClient.get('/attendance/today');
    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons status absensi kosong.');
    }
    return AttendanceTodayResponse.fromJson(data);
  }

  Future<AttendanceHistoryResponse> getHistory({required String month}) async {
    final response = await _apiClient.get(
      '/attendance/history',
      queryParameters: {'month': month},
    );
    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons riwayat absensi kosong.');
    }
    return AttendanceHistoryResponse.fromJson(data);
  }

  Future<ClockActionResult> clockIn({
    required String workMode,
    double? lat,
    double? lng,
    String? notes,
    required bool isMockLocation,
    String? selfiePath,
  }) async {
    final formData = await _buildClockFormData(
      workMode: workMode,
      lat: lat,
      lng: lng,
      notes: notes,
      isMockLocation: isMockLocation,
      selfiePath: selfiePath,
    );

    final response = await _apiClient.postMultipart(
      '/attendance/clock-in',
      formData: formData,
    );
    return _parseClockResult(response.data, fallbackMessage: 'Clock-In berhasil dicatat.');
  }

  Future<ClockActionResult> clockOut({
    double? lat,
    double? lng,
    String? notes,
    required bool isMockLocation,
    String? selfiePath,
  }) async {
    final formData = await _buildClockFormData(
      lat: lat,
      lng: lng,
      notes: notes,
      isMockLocation: isMockLocation,
      selfiePath: selfiePath,
    );

    final response = await _apiClient.postMultipart(
      '/attendance/clock-out',
      formData: formData,
    );
    return _parseClockResult(response.data, fallbackMessage: 'Clock-Out berhasil dicatat.');
  }

  Future<FormData> _buildClockFormData({
    String? workMode,
    double? lat,
    double? lng,
    String? notes,
    required bool isMockLocation,
    String? selfiePath,
  }) async {
    final fields = <String, dynamic>{
      'work_mode': ?workMode,
      'lat': ?lat,
      'lng': ?lng,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      // Kirim '1'/'0' agar kompatibel penuh dengan rule `boolean` Laravel multipart.
      'is_mock_location': isMockLocation ? '1' : '0',
    };

    if (selfiePath != null && selfiePath.isNotEmpty) {
      final fileName = selfiePath.split('/').last;
      fields['selfie'] = await MultipartFile.fromFile(
        selfiePath,
        filename: fileName.isEmpty ? 'selfie.jpg' : fileName,
      );
    }

    return FormData.fromMap(fields);
  }

  ClockActionResult _parseClockResult(
    Map<String, dynamic>? data, {
    required String fallbackMessage,
  }) {
    final rawRecord = data?['record'];
    if (rawRecord is! Map<String, dynamic>) {
      throw const ApiException(message: 'Data absensi yang dikembalikan tidak valid.');
    }
    final message = (data?['message'] as String?)?.trim();
    return ClockActionResult(
      message: (message != null && message.isNotEmpty) ? message : fallbackMessage,
      record: AttendanceRecord.fromJson(rawRecord),
    );
  }
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(apiClient: ref.watch(apiClientProvider)),
);
