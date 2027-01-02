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
    final Response<Map<String, dynamic>> response;
    if (attachmentPath != null && attachmentPath.isNotEmpty) {
      final formData = FormData.fromMap({
        'work_date': workDate,
        'start_time': startTime,
        'end_time': endTime,
        'reason': reason.trim(),
        'attachment': await MultipartFile.fromFile(
          attachmentPath,
          filename: attachmentName ?? attachmentPath.split('/').last,
        ),
      });
      response = await _apiClient.postMultipart('/overtimes', formData: formData);
    } else {
      response = await _apiClient.post(
        '/overtimes',
        data: {
          'work_date': workDate,
          'start_time': startTime,
          'end_time': endTime,
          'reason': reason.trim(),
        },
      );
    }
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
