import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'models/overtime_models.dart';

class OvertimeRepository {
  OvertimeRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<List<OvertimeRequestItem>> fetchRequests() async {
    final response = await _apiClient.get('/overtimes');
    final raw = response.data?['requests'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(OvertimeRequestItem.fromJson)
        .toList();
  }

  Future<String> submitOvertime({
    required String workDate,
    required String startTime,
    required String endTime,
    required String reason,
    String? attachmentPath,
    String? attachmentName,
  }) async {
    final dynamic payload;
    if (attachmentPath != null && attachmentPath.isNotEmpty) {
      payload = FormData.fromMap({
        'work_date': workDate,
        'start_time': startTime,
        'end_time': endTime,
        'reason': reason.trim(),
        'attachment': await MultipartFile.fromFile(
          attachmentPath,
          filename: attachmentName ?? attachmentPath.split('/').last,
        ),
      });
    } else {
      payload = {
        'work_date': workDate,
        'start_time': startTime,
        'end_time': endTime,
        'reason': reason.trim(),
      };
    }

    final response = await _apiClient.post(
      '/overtimes',
      data: payload,
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Pengajuan lembur berhasil dikirim.';
  }

  Future<String> cancelOvertime(int id) async {
    final response = await _apiClient.post('/overtimes/$id/cancel');
    return (response.data?['message'] as String?)?.trim() ??
        'Pengajuan lembur dibatalkan.';
  }
}

final overtimeRepositoryProvider = Provider<OvertimeRepository>(
  (ref) => OvertimeRepository(apiClient: ref.watch(apiClientProvider)),
);
