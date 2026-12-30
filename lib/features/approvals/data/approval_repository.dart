import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'models/approval_models.dart';

class ApprovalRepository {
  ApprovalRepository({required this._apiClient});

  final ApiClient _apiClient;

  Future<ApprovalsQueue> fetchQueue() async {
    final response = await _apiClient.get('/approvals');
    final data = response.data;
    if (data == null) {
      throw const ApiException(message: 'Respons antrean persetujuan kosong.');
    }
    return ApprovalsQueue.fromJson(data);
  }

  Future<String> decideLeave({
    required int id,
    required String decision,
    String? decisionNote,
  }) async {
    final response = await _apiClient.post(
      '/approvals/leaves/$id',
      data: {
        'decision': decision,
        if (decisionNote != null && decisionNote.trim().isNotEmpty)
          'decision_note': decisionNote.trim(),
      },
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Keputusan cuti/izin berhasil disimpan.';
  }

  Future<String> decideOvertime({
    required int id,
    required String decision,
    String? decisionNote,
    int? approvedMinutes,
  }) async {
    final response = await _apiClient.post(
      '/approvals/overtimes/$id',
      data: {
        'decision': decision,
        if (decisionNote != null && decisionNote.trim().isNotEmpty)
          'decision_note': decisionNote.trim(),
        'approved_minutes': ?approvedMinutes,
      },
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Keputusan lembur berhasil disimpan.';
  }

  Future<String> decideReimbursement({
    required String publicId,
    required String decision,
    String? decisionNote,
    String? payoutMethod,
    int? approvedAmount,
  }) async {
    final response = await _apiClient.post(
      '/approvals/reimbursements/$publicId',
      data: {
        'decision': decision,
        if (decisionNote != null && decisionNote.trim().isNotEmpty)
          'decision_note': decisionNote.trim(),
        'payout_method': ?payoutMethod,
        'approved_amount': ?approvedAmount,
      },
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Keputusan reimbursement berhasil disimpan.';
  }

  /// Unduh lampiran privat (struk/surat izin) ke memori untuk pratinjau verifikasi.
  Future<Uint8List> fetchAttachmentBytes(String publicId) {
    return _apiClient.getBytes(
      '/attachments/$publicId',
      queryParameters: const {'inline': 1},
    );
  }
}

final approvalRepositoryProvider = Provider<ApprovalRepository>(
  (ref) => ApprovalRepository(apiClient: ref.watch(apiClientProvider)),
);
