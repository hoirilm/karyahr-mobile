import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/leave_models.dart';

class LeaveRepository {
  LeaveRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<LeavesOverview> fetchOverview() async {
    final response = await _apiClient.get('/leaves');
    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons data cuti kosong.');
    }
    return LeavesOverview.fromJson(data);
  }

  Future<String> submitLeave({
    required int leaveTypeId,
    required String startDate,
    required String endDate,
    required String reason,
    int? delegateEmployeeId,
    String? attachmentPath,
    String? attachmentName,
  }) async {
    final fields = <String, dynamic>{
      'leave_type_id': leaveTypeId,
      'start_date': startDate,
      'end_date': endDate,
      'reason': reason.trim(),
      'delegate_employee_id': ?delegateEmployeeId,
    };

    if (attachmentPath != null && attachmentPath.isNotEmpty) {
      fields['attachment'] = await MultipartFile.fromFile(
        attachmentPath,
        filename: (attachmentName != null && attachmentName.isNotEmpty)
            ? attachmentName
            : attachmentPath.split('/').last,
      );
    }

    final response = await _apiClient.postMultipart(
      '/leaves',
      formData: FormData.fromMap(fields),
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Pengajuan cuti/izin berhasil dikirim.';
  }

  Future<String> cancelLeave(int id) async {
    final response = await _apiClient.post('/leaves/$id/cancel');
    return (response.data?['message'] as String?)?.trim() ??
        'Pengajuan cuti/izin dibatalkan.';
  }
}

final leaveRepositoryProvider = Provider<LeaveRepository>(
  (ref) => LeaveRepository(apiClient: ref.watch(apiClientProvider)),
);
